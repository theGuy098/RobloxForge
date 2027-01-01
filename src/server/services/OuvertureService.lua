--!strict
-- L'ouverture côté serveur : à qui la jouer, où placer le joueur, le protéger pendant la scène, écrire le ruban choisi
-- et la fin. La scène elle-même n'existe que chez le joueur ; les autres ne voient qu'un nouveau venu sur la place.
-- Règles : shared/logic/OuvertureSession. Données : shared/data/OuvertureData.
--
-- Rien n'est écrit au profil avant la fin : une coupure à n'importe quelle seconde rend une scène neuve.
-- Désactivé par défaut : ServerConfig.features.ouverture. À démarrer avant PlayerService.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.OuvertureData)
local Ouverture = require(Shared.logic.Ouverture)
local OuvertureSession = require(Shared.logic.OuvertureSession)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local AuditLog = require(script.Parent.AuditLog)
local CielFenduService = require(script.Parent.CielFenduService)
local ServerConfig = require(Shared.data.ServerConfig)
local PlayerService = require(script.Parent.PlayerService)
local SafeTeleport = require(script.Parent.SafeTeleport)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

local OuvertureService = {}

local WATCH_SECONDS = 2
local GUARD_NAME = "OuvertureGarde"
local BUSY = "OuvertureEnCours"
local RAY_TOP, RAY_LENGTH = 1500, 3000
-- Le personnage arrive un peu après le profil.
local CHARACTER_SECONDS = 15

local sessions: { [Player]: OuvertureSession.Session } = {}
local started = false
local lieux: { [string]: Ouverture.Position }? = nil
local points: { Vector3 } = {}
local relief: any = nil

local groundParams = RaycastParams.new()
groundParams.FilterType = Enum.RaycastFilterType.Include
groundParams.IgnoreWater = true

-- Sol du terrain ; à défaut (terrain absent), la hauteur calculée de la carte.
local function groundAt(x: number, z: number): number
	groundParams.FilterDescendantsInstances = { Workspace.Terrain }
	local hit =
		Workspace:Raycast(Vector3.new(x, RAY_TOP, z), Vector3.new(0, -RAY_LENGTH, 0), groundParams)
	if hit ~= nil then
		return hit.Position.Y
	end
	if relief == nil then
		local ok, reader = pcall(function(): any
			return require(Shared.logic.CarteRelief).new((require :: any)(Shared.data.carte))
		end)
		relief = if ok then reader else false
	end
	return if relief then relief.height(x, z) else 73
end

local function region(): Instance?
	local carte = Workspace:FindFirstChild("Carte")
	return if carte ~= nil then carte:FindFirstChild("ValDAube") else nil
end

local function trouver(modele: string): { x: number, z: number, lacet: number }?
	local racine = region()
	local found = if racine ~= nil then racine:FindFirstChild(modele, true) else nil
	if found == nil or not found:IsA("PVInstance") then
		return nil
	end
	local pivot = found:GetPivot()
	local _, yaw = pivot:ToOrientation()
	return { x = pivot.Position.X, z = pivot.Position.Z, lacet = math.deg(yaw) }
end

-- Lumières de la vallée : mêmes points pour tous, posés au sol une seule fois.
local function lightPoints(centre: Ouverture.Position): { Vector3 }
	local settings = Data.pointsOr
	local random = Random.new(settings.graine)
	local list: { Vector3 } = {}
	for index = 1, settings.total do
		-- De plus en plus loin : elles s'allument d'abord autour du joueur, puis au bout de la vallée.
		local share = (index / settings.total) ^ 1.6
		local distance = settings.proche + (settings.loin - settings.proche) * share
		local angle = random:NextNumber(0, 2 * math.pi)
		local x, z = centre.x + math.cos(angle) * distance, centre.z + math.sin(angle) * distance
		table.insert(list, Vector3.new(x, groundAt(x, z) + 4, z))
	end
	return list
end

local function places(): { [string]: Ouverture.Position }
	local known = lieux
	if known == nil then
		local resolved = Ouverture.lieux(trouver, groundAt)
		lieux, known = resolved, resolved
		points = lightPoints(resolved.place)
	end
	return known :: any
end

-- Marqués avant ce joueur, tous serveurs confondus ; nil si le compteur ne répond pas.
local function markedBefore(player: Player): number?
	local ok, total = pcall(function(): number?
		local world = require(script.Parent.WorldStateService) :: any
		if not world.isStarted() or not world.loaded(Data.serveur.domaine) then
			return nil
		end
		return world.total(Data.serveur.domaine, Data.serveur.cle)
	end)
	if not ok or total == nil then
		return nil
	end
	-- Ceux de ce serveur qui vivent la scène en même temps passent chacun leur tour.
	local before = 0
	local mine = sessions[player]
	for other, session in sessions do
		if
			other ~= player
			and not session.rejouee
			and mine ~= nil
			and session.debut < mine.debut
		then
			before += 1
		end
	end
	return total + before
end

local function guard(player: Player)
	local character = player.Character
	if character ~= nil and character:FindFirstChild(GUARD_NAME) == nil then
		local field = Instance.new("ForceField")
		field.Name = GUARD_NAME
		field.Visible = false
		field.Parent = character
	end
end

local function free(player: Player)
	player:SetAttribute(BUSY, nil)
	local character = player.Character
	local field = if character ~= nil then character:FindFirstChild(GUARD_NAME) else nil
	if field ~= nil then
		field:Destroy()
	end
end

local function bring(player: Player, session: OuvertureSession.Session, id: string)
	local spot = places()[id]
	if spot == nil then
		return
	end
	local offset = Data.departs[session.depart]
	-- Hors du point d'arrivée, l'écart est réduit : le geste se fait au même endroit pour tous.
	local scale = if id == "arrivee" then 1 else 0.4
	local x, z = spot.x + offset[1] * scale, spot.z + offset[2] * scale
	pcall(function()
		player:RequestStreamAroundAsync(Vector3.new(x, spot.y, z), 5)
	end)
	local moved, reason = SafeTeleport.move(player, x, z)
	if not moved then
		moved, reason = SafeTeleport.move(player, spot.x, spot.z)
	end
	if not moved then
		AuditLog.record(
			"ouverture_deplacement",
			{ userId = player.UserId, lieu = id, raison = reason },
			"warn"
		)
	end
end

-- L'histoire reprend après la fête : la redemander serait refaire la scène en moins bien.
local function passerLaFete(player: Player, data: DataService.PlayerData)
	local quete = Data.quete
	local suivi = data.mainQuest
	if (ServerConfig.features :: any).story ~= true or suivi.done[quete.id] then
		return
	end
	suivi.done[quete.id] = true
	suivi.current, suivi.index, suivi.count = nil, 0, 0
	local ok, raison = pcall(function()
		local quests = require(script.Parent.QuestService) :: any
		quests.reward(player, { xp = quete.xp, ecus = quete.ecus })
		quests.refresh(player)
	end)
	if not ok then
		AuditLog.record(
			"ouverture_recompense",
			{ userId = player.UserId, raison = tostring(raison) },
			"warn"
		)
	end
end

-- Joueur d'avant la scène (drapeau allumé après coup) : son histoire a commencé, on ne la lui rejoue pas.
-- Pas le niveau : le tutoriel en donne pendant la scène, et une coupure doit la rendre neuve.
local function dejaJoue(data: DataService.PlayerData): boolean
	return data.storyFlags.lanterne ~= nil or next(data.mainQuest.done) ~= nil
end

local function finish(player: Player, session: OuvertureSession.Session)
	local data = DataService.get(player)
	if data == nil or session.rejouee then
		return
	end
	-- Définitif : un ruban déjà écrit n'est jamais remplacé.
	if data.storyFlags.lanterne == nil and session.ruban ~= nil then
		data.storyFlags.lanterne = session.ruban
	end
	if not data.introSeen then
		data.introSeen = true
		pcall(SuccesEnvois.envoyer, player, "introSeen")
		pcall(function()
			(require(script.Parent.WorldStateService) :: any).add(
				Data.serveur.domaine,
				Data.serveur.cle,
				1
			)
		end)
	end
	passerLaFete(player, data)
	AuditLog.record("ouverture_vue", { userId = player.UserId, ruban = session.ruban })
	CielFenduService.setSeen(player, true)
end

local function apply(player: Player, session: OuvertureSession.Session, effects: { any })
	for _, effect in effects do
		if effect.genre == "deplacer" then
			guard(player)
			bring(player, session, effect.lieu)
		elseif effect.genre == "partir" then
			local known = places()
			local sent: { [string]: any } = {}
			for id, spot in known do
				sent[id] = { spot.x, spot.y, spot.z, spot.lacet }
			end
			RemoteService.push(player, "OuvertureEtat", {
				lieux = sent,
				points = points,
				compte = markedBefore(player),
				rejouee = session.rejouee,
			})
		elseif effect.genre == "terminer" then
			finish(player, session)
		elseif effect.genre == "liberer" then
			free(player)
			if session.phase == "finie" then
				sessions[player] = nil
				-- Même si la scène a échoué chez lui, son ciel est celui de tout le monde.
				CielFenduService.setSeen(player, true)
			end
		end
	end
end

local function open(player: Player, replay: boolean)
	local taken: { [number]: boolean }, count = {}, 0
	for _, session in sessions do
		taken[session.depart] = true
		count += 1
	end
	sessions[player] =
		OuvertureSession.nouvelle(os.clock(), OuvertureSession.place(taken, count), replay)
	player:SetAttribute(BUSY, true)
	guard(player)
end

-- Rejoue la scène à la demande du joueur (réglages, journal). Rien n'est réécrit ; elle peut être passée.
function OuvertureService.replay(player: Player): boolean
	local data = DataService.get(player)
	if not started or data == nil or not data.introSeen or sessions[player] ~= nil then
		return false
	end
	open(player, true)
	CielFenduService.setSeen(player, false)
	apply(
		player,
		sessions[player],
		(OuvertureSession.recevoir(sessions[player], "pret", nil, os.clock()))
	)
	return true
end

function OuvertureService.isPlaying(player: Player): boolean
	return sessions[player] ~= nil
end

local function onReady(player: Player, data: DataService.PlayerData)
	if not data.introSeen and dejaJoue(data) then
		data.introSeen = true
		pcall(SuccesEnvois.envoyer, player, "introSeen")
	end
	CielFenduService.setSeen(player, data.introSeen)
	if not data.introSeen then
		open(player, false)
	end
end

local function onGesture(player: Player, message: string, value: string?): any
	local session = sessions[player]
	if session == nil then
		-- Profil pas encore chargé : le client redemandera. Scène déjà vue : il peut jouer.
		local data = DataService.get(player)
		if message == "pret" and data ~= nil and data.introSeen then
			RemoteService.push(player, "OuvertureEtat", { vue = true })
		end
		return nil
	end
	if message == "pret" then
		local deadline = os.clock() + CHARACTER_SECONDS
		while player.Character == nil and player.Parent == Players and os.clock() < deadline do
			task.wait(0.1)
		end
		if sessions[player] ~= session then
			return nil
		end
	end
	local effects, refused = OuvertureSession.recevoir(session, message, value, os.clock())
	if refused ~= nil then
		AuditLog.record(
			"ouverture_refus",
			{ userId = player.UserId, message = message, raison = refused },
			"warn"
		)
		return nil
	end
	apply(player, session, effects)
	return nil
end

local function watchCharacter(player: Player)
	player.CharacterAdded:Connect(function(character: Model)
		local session = sessions[player]
		if session == nil or not session.protege then
			return
		end
		local root = character:WaitForChild("HumanoidRootPart", CHARACTER_SECONDS)
		if root ~= nil and sessions[player] == session and session.phase == "jeu" then
			guard(player)
			bring(player, session, session.lieu)
		end
	end)
end

function OuvertureService.start()
	assert(not started, "OuvertureService already started")
	started = true
	RemoteService.on("OuvertureGeste", onGesture)
	PlayerService.onReady(onReady)
	Players.PlayerAdded:Connect(watchCharacter)
	for _, player in Players:GetPlayers() do
		watchCharacter(player)
	end
	Players.PlayerRemoving:Connect(function(player: Player)
		sessions[player] = nil
	end)
	task.spawn(function()
		while started do
			task.wait(WATCH_SECONDS)
			for player, session in table.clone(sessions) do
				local character = player.Character
				local spot = if lieux ~= nil then lieux.place else nil
				local distance: number? = nil
				if character ~= nil and spot ~= nil and session.phase == "jeu" then
					local at = character:GetPivot().Position
					distance = math.sqrt((at.X - spot.x) ^ 2 + (at.Z - spot.z) ^ 2)
				end
				apply(player, session, OuvertureSession.surveiller(session, os.clock(), distance))
			end
		end
	end)
end

return OuvertureService
