--!strict
-- Annonce des évènements mondiaux (boss mondial à horaire fixe, saisons) aux joueurs. Ce service n'apparaît
-- AUCUN monstre et ne touche pas au combat : il calcule l'état avec WorldEventFlow et l'envoie via la remote
-- WorldEventState, à la connexion puis à chaque changement visible. Désactivé par défaut :
-- ServerConfig.features.worldEvents (voir docs/evenements_integration.md).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local BossDeMondeData = require(Shared.data.BossDeMondeData)
local ServerConfig = require(Shared.data.ServerConfig)
local WorldEventFlow = require(Shared.logic.WorldEventFlow)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

-- Contrôle une fois par seconde : assez fin pour que le passage à la minute suivante et les seuils
-- (pré-alerte, alerte, apparition, fin) soient annoncés à temps, sans coût sensible.
local TICK_SECONDS = 1
-- À la connexion, on attend que le client ait branché son écouteur : un envoi immédiat serait perdu.
local JOIN_DELAY_SECONDS = 3

local WorldEventService = {}

-- Horloge du service (secondes UTC). Injectable avant start() : les tests et le planning peuvent la remplacer.
WorldEventService.clock = os.time

local started = false
local lastKey: string? = nil
-- Instant de la dernière mort de chaque boss mondial, saisi par le combat (voir recordKill).
local killedAt: { [string]: number } = {}

local function snapshotNow(): WorldEventFlow.Snapshot
	return WorldEventFlow.snapshot(
		WorldEventService.clock(),
		BossDeMondeData.annonces(ServerConfig.features),
		killedAt
	)
end

local function sendTo(player: Player, snapshot: WorldEventFlow.Snapshot)
	-- Un joueur qui vient de partir ne doit pas faire échouer l'envoi aux autres.
	pcall(RemoteService.push, player, "WorldEventState", snapshot)
end

-- Enregistre la mort d'un boss mondial pour que la fenêtre affiche « vaincu ». À appeler depuis le combat
-- le jour où le boss mondial y sera branché. `at` vaut l'horloge du service si elle n'est pas donnée.
function WorldEventService.recordKill(bossId: string, at: number?)
	if type(bossId) ~= "string" or bossId == "" then
		return
	end
	-- Un instant NaN ou infini empoisonnerait la comparaison avec les créneaux : on retombe sur l'horloge.
	local instant: number = if type(at) == "number"
			and at == at
			and at ~= math.huge
			and at ~= -math.huge
		then at
		else WorldEventService.clock()
	killedAt[bossId] = instant
end

-- Dernière mort connue de ce boss sur ce serveur, ou nil (marché des informations).
function WorldEventService.lastKill(bossId: string): number?
	return killedAt[bossId]
end

-- Recalcule l'état et l'envoie à tous les joueurs seulement s'il a changé visiblement.
local function tick()
	local snapshot = snapshotNow()
	local key = WorldEventFlow.keyOf(snapshot)
	if key == lastKey then
		return
	end
	lastKey = key
	for _, player in Players:GetPlayers() do
		sendTo(player, snapshot)
	end
end

-- Démarre l'annonce. Idempotent : un second appel ne lance pas une seconde boucle.
function WorldEventService.start()
	if started then
		return
	end
	started = true
	Players.PlayerAdded:Connect(function(player: Player)
		task.delay(JOIN_DELAY_SECONDS, function()
			if player.Parent ~= nil then
				sendTo(player, snapshotNow())
			end
		end)
	end)
	task.spawn(function()
		while true do
			local ok, err = pcall(function(): any
				tick()
				return nil
			end)
			if not ok then
				warn("[RobloxForge] WorldEventService : " .. tostring(err))
			end
			task.wait(TICK_SECONDS)
		end
	end)
end

return WorldEventService
