--!strict
-- Voyage libre : téléportation depuis la carte, vers un lieu connu ou un point du terrain. Réservé au profil
-- « balade » (drapeau `voyageLibre`), pour visiter vite tout ce qui est construit : dans le vrai jeu, on voyage à pied,
-- à cheval ou avec un passeur. Le serveur choisit le point d'arrivée (SafeGround) : le client ne donne qu'une intention.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local LieuxVisite = require(Shared.data.carte.LieuxVisite)
local SafeGround = require(Shared.logic.SafeGround)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SafeTeleport = require(script.Parent.SafeTeleport)
local TerrainContinent = require(script.Parent.TerrainContinent)

-- Le continent monte à 2 800 studs : le rayon qui cherche le sol part au-dessus du plus haut sommet.
local CAST_TOP = 3200
local CAST_LENGTH = 3600
local COOLDOWN = 1.5 -- secondes entre deux voyages d'un joueur
local STREAM_TIMEOUT = 6 -- secondes d'attente du décor avant l'arrivée

local VoyageLibreService = {}

local lastTrip: { [Player]: number } = setmetatable({}, { __mode = "k" }) :: any
-- Joueurs dont l'arrivée se prépare : l'attente (10 s au plus) dépasse le délai entre deux voyages.
local enRoute: { [Player]: boolean } = setmetatable({}, { __mode = "k" }) :: any

local function folderOf(path: string): Instance?
	local current: Instance? = Workspace:FindFirstChild("Carte")
	for name in string.gmatch(path, "[^/]+") do
		current = if current ~= nil then current:FindFirstChild(name) else nil
	end
	return if current ~= nil and #current:GetChildren() > 0 then current else nil
end

local function available(): { any }
	local list = {}
	for _, lieu in LieuxVisite do
		if folderOf(lieu.dossier) ~= nil then
			table.insert(list, { id = lieu.id, x = lieu.x, z = lieu.z })
		end
	end
	return list
end

-- Raison du refus dans les mots attendus par la carte.
local function reasonOf(reason: string?): string
	return if reason == SafeGround.WATER
		then "eau"
		elseif reason == "no_character" then "perso"
		else "vide"
end

local function travel(player: Player, x: number, z: number, toward: { x: number, z: number }?): any
	local now = os.clock()
	if enRoute[player] or now - (lastTrip[player] or -COOLDOWN) < COOLDOWN then
		return { ok = false, reason = "attente" }
	end
	local character = player.Character
	local humanoid = if character ~= nil then character:FindFirstChildOfClass("Humanoid") else nil
	if character == nil or humanoid == nil or humanoid.Health <= 0 then
		return { ok = false, reason = "perso" }
	end
	-- Le sol de l'arrivée d'abord : sans lui, SafeTeleport ne trouve rien et répond « vide ».
	enRoute[player] = true
	local appel, pret = pcall(TerrainContinent.preparer, player, x, z)
	enRoute[player] = nil
	lastTrip[player] = os.clock() -- un voyage raté compte aussi : pas d'essais en rafale
	if not appel or not pret then
		TerrainContinent.annuler(player)
		return { ok = false, reason = "attente" }
	end
	if player.Character ~= character or humanoid.Health <= 0 then
		TerrainContinent.annuler(player)
		return { ok = false, reason = "perso" }
	end
	local feet, reason = SafeTeleport.find(x, z)
	if feet == nil then
		TerrainContinent.annuler(player)
		return { ok = false, reason = reasonOf(reason) }
	end
	humanoid.Sit = false
	-- Le téléphone reçoit d'abord le décor de l'arrivée : ni chute, ni village qui apparaît sous les pieds.
	pcall(function()
		player:RequestStreamAroundAsync(feet, STREAM_TIMEOUT)
	end)
	local ok, moveReason = SafeTeleport.move(player, x, z)
	if not ok then
		TerrainContinent.annuler(player)
		return { ok = false, reason = reasonOf(moveReason) }
	end
	local after = player.Character
	if toward ~= nil and after ~= nil then
		local position = after:GetPivot().Position
		local target = Vector3.new(toward.x, position.Y, toward.z)
		if (target - position).Magnitude > 1 then
			after:PivotTo(CFrame.lookAt(position, target))
		end
	end
	return { ok = true }
end

function VoyageLibreService.start()
	SafeGround.CONFIG.castTop = CAST_TOP
	SafeGround.CONFIG.castLength = CAST_LENGTH
	RemoteService.on("VoyageLieux", function(_player: Player): any
		return available()
	end)
	RemoteService.on(
		"VoyageAller",
		function(player: Player, id: string, x: number?, z: number?): any
			if id == "" then
				if x == nil or z == nil then
					return { ok = false, reason = "inconnu" }
				end
				return travel(player, x, z, nil)
			end
			for _, lieu in LieuxVisite do
				if lieu.id == id and folderOf(lieu.dossier) ~= nil then
					return travel(player, lieu.x, lieu.z, lieu.vers)
				end
			end
			return { ok = false, reason = "inconnu" }
		end
	)
end

return VoyageLibreService
