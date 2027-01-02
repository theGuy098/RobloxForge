--!strict
-- Les boss de monde dans le monde : à l'heure de WorldEventFlow, WorldService les pose (corps, vie, butin),
-- BossMondeCombat les fait jouer, et ils disparaissent à la fin de leur fenêtre ou à leur mort. Chaque joueur
-- n'est payé qu'une fois par apparition, même en changeant de serveur (`profile.bossDeMonde`).
-- Drapeaux `bossDeMonde`, `bossTelegraph` (les zones) et `terrainContinent` : sans les trois, rien.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Data = require(Shared.data.BossDeMondeData)
local ServerConfig = require(Shared.data.ServerConfig)
local WorldBossSchedule = require(Shared.logic.WorldBossSchedule)
local WorldEventFlow = require(Shared.logic.WorldEventFlow)
local DataService = require(script.Parent.Parent.persistence.DataService)

local PERIODE = 2
-- Le temps de voir la mort avant que le corps parte.
local ADIEU = 3

export type Outils = {
	pose: (id: string, fiche: any, x: number, z: number) -> any?,
	retire: (monster: any) -> (),
}

type Present = { id: string, startsAt: number, endsAt: number }

local BossDeMonde = {}

local outils: Outils? = nil
local presents: { [any]: Present } = {}
-- Apparition déjà posée sur ce serveur : un boss abattu ne revient pas avant la suivante.
local poses: { [string]: number } = {}

function BossDeMonde.actif(): boolean
	local features = ServerConfig.features :: any
	return features.bossDeMonde == true
		and features.bossTelegraph == true
		and features.terrainContinent == true
end

-- Allumé, ces espèces ne sortent plus au hasard dans la nature : elles n'ont que leur heure.
function BossDeMonde.filtre(bosses: { any }): { any }
	if not BossDeMonde.actif() then
		return bosses
	end
	local out = {}
	for _, spawn in bosses do
		if Data.fiches[spawn.species.id] == nil then
			table.insert(out, spawn)
		end
	end
	return out
end

function BossDeMonde.battre(now: number)
	local tools = outils
	if tools == nil then
		return
	end
	for monster, present in presents do
		if now >= present.endsAt or monster.part.Parent == nil then
			presents[monster] = nil
			if monster.part.Parent ~= nil then
				tools.retire(monster)
			end
		end
	end
	for _, def in WorldEventFlow.bosses do
		local open = WorldBossSchedule.active(now, def :: any)
		local fiche, lieu = Data.fiches[def.id], Data.lieux[def.id]
		if open ~= nil and fiche ~= nil and lieu ~= nil and poses[def.id] ~= open.startsAt then
			local monster = tools.pose(def.id, fiche, lieu.x, lieu.z)
			if monster ~= nil then
				poses[def.id] = open.startsAt
				presents[monster] = { id = def.id, startsAt = open.startsAt, endsAt = open.endsAt }
			end
		end
	end
end

function BossDeMonde.estMondial(monster: any): boolean
	return presents[monster] ~= nil
end

-- Les vainqueurs pas encore payés pour cette apparition, notés au passage. Un champ abîmé n'est ni payé ni
-- réécrit.
function BossDeMonde.primes(monster: any, winners: { any }): { any }
	local present = presents[monster]
	local out = {}
	if present == nil then
		return out
	end
	for _, winner in winners do
		local data: any = DataService.get(winner.player)
		if data == nil then
			continue
		end
		if data.bossDeMonde == nil then
			data.bossDeMonde = {}
		end
		local paid = data.bossDeMonde
		if type(paid) == "table" and paid[present.id] ~= present.startsAt then
			paid[present.id] = present.startsAt
			table.insert(out, winner)
		end
	end
	return out
end

-- Abattu : il s'en va, et ne réapparaît pas pendant cette fenêtre.
function BossDeMonde.mort(monster: any)
	local tools = outils
	if tools == nil or presents[monster] == nil then
		return
	end
	task.delay(ADIEU, function()
		if presents[monster] ~= nil then
			presents[monster] = nil
			tools.retire(monster)
		end
	end)
end

function BossDeMonde.demarre(given: Outils)
	if outils ~= nil or not BossDeMonde.actif() then
		return
	end
	outils = given
	task.spawn(function()
		while true do
			local ok, err = pcall(BossDeMonde.battre :: any, os.time())
			if not ok then
				warn("[RobloxForge] BossDeMonde : " .. tostring(err))
			end
			task.wait(PERIODE)
		end
	end)
end

return BossDeMonde
