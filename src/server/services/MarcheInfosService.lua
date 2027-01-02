--!strict
-- Informateurs en ville : vendent des renseignements vérifiés à l'instant de l'achat et rachètent ce que le
-- joueur a vu lui-même. Règles dans shared/logic/MarcheInfos. Drapeau `marcheInfos`, éteint : `start` ne fait rien.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local BossDeMondeData = require(Shared.data.BossDeMondeData)
local Data = require(Shared.data.MarcheInfosData)
local ServicesVilleData = require(Shared.data.ServicesVilleData)
local Decouvertes = require(Shared.logic.Decouvertes)
local Logic = require(Shared.logic.MarcheInfos)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ProgressionService = require(script.Parent.ProgressionService)
local TradeGel = require(script.Parent.TradeGel)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local TAG = "Informateur"
local PERIODE = 3

local MarcheInfosService = {}

export type Deps = {
	shortage: (cityId: string, playerId: string) -> (string?, number),
	lastKill: (bossId: string) -> number?,
	routes: any,
}

local deps: Deps
local started = false

local function enabled(name: string): boolean
	return (ServerConfig.features :: any)[name] == true
end

local function worldDeps(): Deps
	local MarketService = require(script.Parent.MarketService)
	local WorldEventService = require(script.Parent.WorldEventService)
	return {
		shortage = MarketService.shortage,
		lastKill = WorldEventService.lastKill,
		routes = require(Shared.data.carte.Routes),
	}
end

local function rootOf(player: Player): BasePart?
	local character = player.Character
	return character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
end

local function spot(ville: any): (number, number, number)
	local at = ville.coffre
	return at[1] + Data.decalage.x, at[2], at[3] + Data.decalage.z
end

-- La ville dont l'informateur est à portée du personnage, d'après sa position côté serveur.
local function informerOf(player: Player): (string?, number, number)
	local root = rootOf(player)
	if root == nil then
		return nil, 0, 0
	end
	local position = root.Position
	for cityId, ville in ServicesVilleData.villes do
		local x, y, z = spot(ville)
		local dx, dy, dz = position.X - x, position.Y - y, position.Z - z
		if dx * dx + dz * dz <= Data.porteeInformateur ^ 2 and math.abs(dy) <= 30 then
			return cityId, x, z
		end
	end
	return nil, 0, 0
end

-- Les genres dont le monde de ce serveur a vraiment la matière.
local function genres(): { string }
	local feature = { boss = "worldEvents", lieu = "decouvertes" }
	local out = {}
	for _, genre in Data.genres do
		local name = (feature :: any)[genre]
		if
			(name == nil or enabled(name))
			and (genre ~= "route" or enabled("rifts") or enabled("hazards"))
		then
			table.insert(out, genre)
		end
	end
	return out
end

local function snapshot(player: Player, data: any): any
	local now = os.time()
	local book = Logic.carnet(data, now)
	if book == nil then
		return nil
	end
	local offers = {}
	for _, genre in genres() do
		table.insert(offers, { genre = genre, prix = Data.prix[genre] })
	end
	-- Le lieu appris, trouvé depuis : la page le dit.
	local found: { [string]: boolean } = {}
	local learnt = book.infos.lieu
	if learnt ~= nil and Decouvertes.trouve(data, learnt.lieu) then
		found[learnt.lieu] = true
	end
	return {
		trouvees = found,
		ville = (informerOf(player)),
		ecus = data.ecus,
		now = now,
		offres = offers,
		infos = book.infos,
		ventes = Logic.ventes(book, data),
		achats = book.achats,
		maxAchats = Data.maxAchatsJour,
		gains = book.gains,
		maxGains = Data.maxGainsJour,
	}
end

local function truth(
	player: Player,
	data: any,
	genre: string,
	cityId: string,
	x: number,
	z: number
): any
	local now = os.time()
	if genre == "boss" then
		return Logic.boss(now, deps.lastKill, BossDeMondeData.annonces(ServerConfig.features))
	elseif genre == "lieu" then
		return Logic.lieu(now, data, x, z)
	elseif genre == "matiere" then
		local key, quantity = deps.shortage(cityId, tostring(player.UserId))
		return Logic.matiere(now, cityId, key, quantity)
	end
	return Logic.route(now, deps.routes, { rifts = enabled("rifts"), hazards = enabled("hazards") })
end

local function state(player: Player): any
	local data: any = DataService.get(player)
	return if data == nil then nil else snapshot(player, data)
end

-- Aucune attente entre la vérification, l'écriture et le paiement.
local function action(player: Player, verb: string, what: string): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, raison = "profil" }
	end
	local cityId, x, z = informerOf(player)
	local function reply(reason: string?): any
		return { ok = reason == nil, raison = reason, etat = snapshot(player, data) }
	end
	if cityId == nil then
		return reply("loin")
	end
	local book = Logic.carnet(data, os.time())
	if book == nil then
		return reply("profil")
	end
	if verb == "acheter" then
		if table.find(genres(), what) == nil then
			return reply("genre")
		end
		local info = truth(player, data, what, cityId, x, z)
		local free = data.ecus - TradeGel.frozenEcus(player)
		local refused = Logic.acheter(book, what, free, info)
		if refused ~= nil then
			return reply(refused)
		end
		data.ecus -= Data.prix[what]
		ProgressionService.pushInitial(player)
		return reply(nil)
	end
	local ecus, refused = Logic.vendre(book, data, what)
	if ecus == nil then
		return reply(refused)
	end
	ProgressionService.grant(player, 0, ecus)
	return reply(nil)
end

-- Un petit bonhomme encapuchonné ; la page pose son invite dessus (étiquette « Informateur »).
local function place(folder: Instance, cityId: string, ville: any)
	local x, y, z = spot(ville)
	local model = Instance.new("Model")
	model.Name = cityId
	local function part(name: string, size: Vector3, height: number, color: Color3): Part
		local piece = Instance.new("Part")
		piece.Name = name
		piece.Anchored = true
		piece.CanCollide = false
		piece.Size = size
		piece.CFrame = CFrame.new(x, y + height, z)
		piece.Color = color
		piece.Material = Enum.Material.Fabric
		piece.Parent = model
		return piece
	end
	local body = part("Manteau", Vector3.new(2.4, 4, 1.6), 2, Color3.fromRGB(62, 52, 72))
	part("Tete", Vector3.new(1.4, 1.4, 1.4), 4.7, Color3.fromRGB(214, 170, 130))
	part("Capuche", Vector3.new(1.8, 0.8, 1.8), 5.6, Color3.fromRGB(62, 52, 72))
	model.PrimaryPart = body
	body:SetAttribute("VilleId", cityId)
	CollectionService:AddTag(body, TAG)
	model.Parent = folder
end

local function watch()
	local now = os.time()
	for _, player in Players:GetPlayers() do
		local root = rootOf(player)
		local data: any = DataService.get(player)
		if root ~= nil and data ~= nil then
			local book = Logic.carnet(data, now)
			if book ~= nil then
				Logic.voirFaille(book, now, root.Position.X, root.Position.Z)
			end
		end
	end
end

function MarcheInfosService.start(injected: Deps?)
	if started or not enabled("marcheInfos") then
		return
	end
	started = true
	deps = injected or worldDeps()
	RemoteService.on("MarcheInfosEtat", state)
	RemoteService.on("MarcheInfosAction", action)
	local folder = Instance.new("Folder")
	folder.Name = "Informateurs"
	for cityId, ville in ServicesVilleData.villes do
		place(folder, cityId, ville)
	end
	folder.Parent = workspace
	if enabled("rifts") then
		task.spawn(function()
			while true do
				local ok, err = pcall(watch :: any)
				if not ok then
					warn("[RobloxForge] MarcheInfosService : " .. tostring(err))
				end
				task.wait(PERIODE)
			end
		end)
	end
end

return MarcheInfosService
