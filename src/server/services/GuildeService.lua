--!strict
-- La Tour de la Guilde côté serveur : inscription, rangs, tableau de contrats, prise, avancée par les faits de jeu,
-- remise et prime. Les règles sont dans shared/logic (Rangs, Contrats) ; le carnet vit dans `storyFlags`.
-- Rien ne se passe tant que `start` n'est pas appelé (drapeau « guilde », voir branchement).

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ContratsData = require(Shared.data.ContratsData)
local Contrats = require(Shared.logic.Contrats)
local Rangs = require(Shared.logic.Rangs)
local AuditLog = require(script.Parent.AuditLog)
local NpcService = require(script.Parent.NpcService)
local ProgressionService = require(script.Parent.ProgressionService)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local ServerConfig = require(Shared.data.ServerConfig)

-- Contrats des autres régions (drapeau `contratsRegions`) : seuls ceux que les drapeaux allumés permettent de finir.
if ServerConfig.features.contratsRegions then
	(require(Shared.logic.ContratsRegions) :: any).installer(
		Contrats,
		function(drapeau: string): boolean
			return (ServerConfig.features :: any)[drapeau] == true
		end
	)
end

local DAY = 86400

local GuildeService = {}

local started = false

local function maintenant(): number
	return os.time()
end

-- Carnet mis au jour du joueur ; nil si son profil n'est pas (ou plus) chargé.
local function ouvrir(player: Player): (any, Rangs.Carnet?)
	local data: any = DataService.get(player)
	if data == nil then
		return nil, nil
	end
	local carnet = Rangs.lire(data)
	Contrats.auJour(carnet, maintenant() // DAY)
	return data, carnet
end

local function ligne(contrat: Contrats.Contrat, carnet: Rangs.Carnet): { [string]: any }
	local xp, ecus = Contrats.prime(contrat, Contrats.minutesPayees(contrat))
	return {
		id = contrat.id,
		vie = contrat.vie,
		texte = contrat.texte,
		role = contrat.role,
		cible = contrat.cible,
		lieux = contrat.lieux,
		heures = contrat.heures,
		debout = contrat.debout,
		quantite = contrat.quantite,
		minutes = contrat.minutes,
		rangRequis = contrat.rangRequis,
		verrou = carnet.rang < contrat.rangRequis,
		xp = xp,
		ecus = ecus,
	}
end

local function vue(data: any, carnet: Rangs.Carnet): { [string]: any }
	local enCours = {}
	local pris: { [string]: boolean } = {}
	for _, un in carnet.enCours do
		local contrat = Contrats.trouver(un.id)
		if contrat ~= nil then
			pris[un.id] = true
			local row = ligne(contrat, carnet)
			row.fait = Contrats.compte(contrat, un.fait)
			row.pret = Contrats.pret(contrat, un.fait)
			table.insert(enCours, row)
		end
	end
	-- Les contrats du palier du joueur ; s'ils lui sont fermés par son rang, ceux d'en dessous les précèdent.
	local palier = Contrats.palierDe(data.level)
	local paliers = { palier }
	while palier > 1 and carnet.rang < ContratsData.rangParPalier[palier] do
		palier -= 1
		table.insert(paliers, 1, palier)
	end
	local tableau = {}
	for _, p in paliers do
		for _, contrat in Contrats.tableau(carnet.jour, p) do
			if not pris[contrat.id] and table.find(carnet.rendus, contrat.code) == nil then
				table.insert(tableau, ligne(contrat, carnet))
			end
		end
	end
	local manque = Rangs.manque(carnet, data.level)
	return {
		rang = carnet.rang,
		merites = carnet.merites,
		vies = carnet.vies,
		manque = manque,
		peutMonter = manque ~= nil
			and manque.merites == 0
			and manque.vies == 0
			and manque.niveau == 0,
		tableau = tableau,
		enCours = enCours,
	}
end

type Action = (data: any, carnet: Rangs.Carnet) -> (boolean, string?, Contrats.Paie?)

-- Toute action suit le même chemin : la règle, puis l'écriture, et seulement ensuite la prime.
local function agir(player: Player, action: Action?): { [string]: any }
	local data, carnet = ouvrir(player)
	if carnet == nil then
		return { ok = false, reason = "pas_charge" }
	end
	if action == nil then
		return { ok = true, vue = vue(data, carnet) }
	end
	local ok, reason, paie = action(data, carnet)
	if ok and not Rangs.ecrire(data, carnet) then
		ok, reason, paie = false, "carnet_plein", nil
	end
	if not ok then
		-- Le carnet n'a pas été écrit : la vue repart du profil.
		local _, relu = ouvrir(player)
		return { ok = false, reason = reason, vue = vue(data, relu :: Rangs.Carnet) }
	end
	if paie ~= nil then
		ProgressionService.grant(player, paie.xp, paie.ecus)
		AuditLog.record(
			"guilde_contrat",
			{ userId = player.UserId, xp = paie.xp, ecus = paie.ecus, merites = paie.merites }
		)
	end
	return { ok = true, vue = vue(data, carnet), paie = paie }
end

function GuildeService.etat(player: Player)
	return agir(player, nil)
end

function GuildeService.inscrire(player: Player)
	return agir(player, function(_, carnet)
		local ok, reason = Rangs.inscrire(carnet)
		return ok, reason, nil
	end)
end

function GuildeService.monter(player: Player)
	return agir(player, function(data, carnet)
		local ok, reason = Rangs.monter(carnet, data.level)
		return ok, reason, nil
	end)
end

function GuildeService.prendre(player: Player, id: any)
	return agir(player, function(data, carnet)
		local ok, reason = Contrats.prendre(carnet, id, data.level, maintenant())
		return ok, reason, nil
	end)
end

function GuildeService.abandonner(player: Player, id: any)
	return agir(player, function(_, carnet)
		local ok, reason = Contrats.abandonner(carnet, id)
		return ok, reason, nil
	end)
end

function GuildeService.rendre(player: Player, id: any)
	return agir(player, function(_, carnet)
		return Contrats.rendre(carnet, id, maintenant())
	end)
end

-- Pour la porte et l'ascenseur de la Tour.
function GuildeService.etageOuvert(player: Player, etage: number): boolean
	local data = DataService.get(player)
	return data ~= nil and Rangs.etageOuvert(Rangs.lire(data).rang, etage)
end

local function changer(player: Player, changement: (carnet: Rangs.Carnet) -> boolean)
	local data, carnet = ouvrir(player)
	if carnet ~= nil and changement(carnet) and Rangs.ecrire(data, carnet) then
		RemoteService.push(player, "GuildeChanged", { ok = true, vue = vue(data, carnet) })
	end
end

-- Reçoit de GameEvents les faits de quête (« kill », « gather », « craft », « reach »).
function GuildeService.receive(player: Player, name: string, payload: any)
	if not started then
		return
	end
	changer(player, function(carnet)
		return Contrats.fait(carnet, name, payload, Lighting.ClockTime)
	end)
end

local function surveiller(player: Player)
	local function suivre(character: Model)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid ~= nil and humanoid:IsA("Humanoid") then
			humanoid.Died:Connect(function()
				changer(player, Contrats.tombe)
			end)
		end
	end
	player.CharacterAdded:Connect(suivre)
	if player.Character ~= nil then
		task.spawn(suivre, player.Character)
	end
end

function GuildeService.start()
	assert(not started, "GuildeService already started")
	started = true
	NpcService.watchPlaces(Contrats.reperes())
	RemoteService.on("GuildeEtat", GuildeService.etat)
	RemoteService.on("GuildeInscrire", GuildeService.inscrire)
	RemoteService.on("GuildeMonter", GuildeService.monter)
	RemoteService.on("GuildePrendre", GuildeService.prendre)
	RemoteService.on("GuildeAbandonner", GuildeService.abandonner)
	RemoteService.on("GuildeRendre", GuildeService.rendre)
	Players.PlayerAdded:Connect(surveiller)
	for _, player in Players:GetPlayers() do
		surveiller(player)
	end
end

return GuildeService
