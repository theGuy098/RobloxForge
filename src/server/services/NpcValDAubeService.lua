--!strict
-- Fait vivre les 43 habitants du Val d'Aube dans Workspace.Carte.ValDAube, sans Workspace.World (NpcService n'ouvre
-- rien sans lui). Données : shared/data/NpcValDAube (qui, où), shared/logic/npc/ValDAube (l'heure et le lieu),
-- shared/data/textes/Habitants (ce qu'ils disent). Ce service ne fait que les poser : chacun prend sa place de l'heure
-- au moment de l'ouverture, le déplacement en continu reste à faire (voir .claude/branchement/habitants.md).
-- NON VÉRIFIÉ EN STUDIO : l'apparition réelle, le sol mesuré et les visages n'ont été ni vus ni joués.

local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GameClock = require(Shared.logic.GameClock)
local Habitants = require(Shared.data.textes.Habitants)
local NpcData = require(Shared.data.NpcData)
local NpcLines = require(Shared.data.NpcLines)
local NpcRoster = require(Shared.logic.NpcRoster)
local NpcValDAube = require(Shared.data.NpcValDAube)
local ServerConfig = require(Shared.data.ServerConfig)
local ValDAube = require(Shared.logic.npc.ValDAube)

local NpcService = require(script.Parent.NpcService)

local NpcValDAubeService = {}

local MAP_WAIT_SECONDS = 60
local FALLBACK_Y = 0
-- Le lieu unique déclaré à NpcService : à l'origine du monde, les habitants sont posés en coordonnées du monde.
local PLACE_ID = NpcValDAube.village

local opened = false

local function currentClock(): number
	return GameClock.hour(
		ServerConfig.features.dayNightWeather,
		Workspace:GetServerTimeNow(),
		Lighting.ClockTime
	)
end

-- Hauteur de départ du rayon vers le sol : celle du village posé, à défaut le pivot du modèle.
local function heightOf(village: Instance): number
	if village:IsA("Model") then
		return village:GetPivot().Position.Y
	end
	return FALLBACK_Y
end

-- Les personnages au format NpcData.Npc, un par habitant ; la place du moment vient de ValDAube.lieuAt.
local function buildPeople(clock: number): { any }
	ValDAube.prepare()
	local people = {}
	for _, h in NpcValDAube.habitants do
		local voix = Habitants.voix[h.cle]
		local lieu = ValDAube.lieuAt(h.id, clock, "normal")
		local point = if lieu then ValDAube.pointOf(lieu, h.id) else nil
		if voix == nil or point == nil then
			continue
		end
		local text = voix.fr.dit[1]
		table.insert(people, {
			id = h.id,
			female = h.female,
			place = PLACE_ID,
			role = "habitant",
			name = voix.fr.nom,
			title = h.titre,
			authored = true,
			x = point.x,
			z = point.z,
			faceX = point.x + math.sin(point.yaw or 0),
			faceZ = point.z + math.cos(point.yaw or 0),
			look = NpcRoster.look(NpcLines, h.id, NpcData.outfits.habitant),
			-- Visage et tenue imposés par l'habitant (lus par NpcLook.describe).
			signature = h.signature,
			dialogue = {
				start = { text = text, choices = {}, textKey = "hab_" .. h.cle .. "_dit1" },
			},
		})
	end
	return people
end

-- Ouvre le village : à appeler une fois, au démarrage serveur. Renvoie le nombre d'habitants posés.
function NpcValDAubeService.open(): number
	if opened then
		return 0
	end
	local carte = Workspace:WaitForChild("Carte", MAP_WAIT_SECONDS)
	local village = if carte then carte:WaitForChild("ValDAube", MAP_WAIT_SECONDS) else nil
	if village == nil then
		return 0
	end
	opened = true
	-- Points nommés exportés par `pose` (lits, chaises, portes) : absents, chaque lieu retombe sur sa zone.
	local ok, named = pcall(function()
		return (require :: any)(Shared.data.carte.PointsValDAube)
	end)
	ValDAube.setPoints(if ok then named else {})
	local people = buildPeople(currentClock())
	NpcService.addPeople(
		{ { id = PLACE_ID, name = "Val d'Aube", x = 0, y = heightOf(village), z = 0 } },
		people
	)
	NpcService.openValDAube(village)
	return #people
end

-- Drapeau « habitantsVal ».
function NpcValDAubeService.start()
	NpcValDAubeService.open()
end

return NpcValDAubeService
