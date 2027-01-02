--!strict
-- Hospice (drapeau `hospice`, éteint : rien n'est branché). Le serveur pose la blessure après une chute
-- (DeathService), compte le temps, fait payer et vérifie l'aide aux malades. NON VÉRIFIÉ EN STUDIO.

local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.HospiceData)
local ServerConfig = require(Shared.data.ServerConfig)
local Logic = require(Shared.logic.Hospice)
local Trajet = require(Shared.logic.Trajet)
local DataService = require(script.Parent.Parent.persistence.DataService)
local AuditLog = require(script.Parent.AuditLog)
local DeathService = require(script.Parent.DeathService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local TradeGel = require(script.Parent.TradeGel)

local HospiceService = {}

-- Attribut du joueur lu par CombatActionService : part de dégâts perdue.
HospiceService.ATTRIBUTE = "BlessureLongue"

local started = false
local near: (player: Player) -> boolean
local clock: () -> number = os.time
local random = Random.new()
local patients: { [Player]: { need: string, readyAt: number } } = {}

local function defaultNear(player: Player): boolean
	local root = player.Character and player.Character:FindFirstChild("HumanoidRootPart")
	if root == nil then
		return false
	end
	local position = (root :: BasePart).Position
	if Trajet.villeEn(position.X, position.Z) ~= nil then
		return true
	end
	for _, place in CollectionService:GetTagged(Data.placeTag) do
		if place:IsA("BasePart") and ((place :: BasePart).Position - position).Magnitude <= 40 then
			return true
		end
	end
	return false
end

function HospiceService.apply(player: Player)
	local data: any = DataService.get(player)
	if data == nil then
		return
	end
	local hurt = Logic.remaining(data, clock()) > 0
	player:SetAttribute(HospiceService.ATTRIBUTE, if hurt then Data.damagePenalty else nil)
end

local function patientOf(player: Player): { need: string, readyAt: number }
	local patient = patients[player]
	if patient == nil then
		patient = { need = Data.needs[random:NextInteger(1, #Data.needs)], readyAt = 0 }
		patients[player] = patient
	end
	return patient
end

local function view(player: Player, reason: string?): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	local now = clock()
	HospiceService.apply(player)
	return {
		ok = reason == nil,
		reason = reason,
		vue = {
			left = Logic.remaining(data, now),
			price = Logic.price(data, now),
			ecus = data.ecus,
			near = near(player),
			patient = patientOf(player).need,
			helps = Logic.helpsToday(data, math.floor(now / 86400)),
			cap = Data.helpsPerDay,
		},
	}
end

local function pay(player: Player): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	if not near(player) then
		return view(player, "loin")
	end
	local price = Logic.price(data, clock())
	local reason = Logic.pay(data, clock(), TradeGel.frozenEcus(player))
	if reason == nil then
		AuditLog.record("hospice_paid", { userId = player.UserId, price = price })
		ProgressionService.pushInitial(player)
	end
	return view(player, reason)
end

local function help(player: Player, answer: string): any
	local data: any = DataService.get(player)
	if data == nil then
		return { ok = false, reason = "indisponible" }
	end
	if not near(player) then
		return view(player, "loin")
	end
	local now = clock()
	local patient = patientOf(player)
	if now < patient.readyAt then
		return view(player, "attends")
	end
	local reason = Logic.help(data, patient.need, answer, now, math.floor(now / 86400))
	if reason == nil then
		patient.need = Data.needs[random:NextInteger(1, #Data.needs)]
		patient.readyAt = now + Data.helpCooldownSeconds
		if (ServerConfig.features :: any).experienceMetiers == true then
			local hub = (require :: any)(script.Parent.GameEvents)
			pcall(hub.emit, player, "patientHelped")
		end
	elseif reason == "mauvais" then
		patient.readyAt = now + 2
	end
	return view(player, reason)
end

local function fallen(player: Player, cause: string)
	local data: any = DataService.get(player)
	if data ~= nil and Logic.wound(data, cause, clock()) then
		HospiceService.apply(player)
		RemoteService.push(player, "HospiceAvis", true)
	end
end

-- `deps` (essais) : `near(player)`, `now()`.
function HospiceService.start(deps: { near: ((Player) -> boolean)?, now: (() -> number)? }?)
	if started or (ServerConfig.features :: any).hospice ~= true then
		return
	end
	started = true
	near = (deps and deps.near) or defaultNear
	clock = (deps and deps.now) or os.time
	DeathService.onReport(fallen)
	RemoteService.on("HospiceEtat", function(player: Player): any
		return view(player)
	end)
	RemoteService.on("HospicePayer", pay)
	RemoteService.on("HospiceAider", help)
	Players.PlayerRemoving:Connect(function(player: Player)
		patients[player] = nil
	end)
	task.spawn(function()
		while true do
			task.wait(15)
			for _, player in Players:GetPlayers() do
				HospiceService.apply(player)
			end
		end
	end)
end

return HospiceService
