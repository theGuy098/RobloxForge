--!strict
-- Panneau du destin côté serveur : donne de l'XP de branche selon les actions du joueur
-- (chasse, coffres, exploration, forge, artisanat, quêtes de villageois, arme et armures portées),
-- et envoie l'état au client. Les bonus eux-mêmes sont appliqués par ProgressionService / CombatService.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Destiny = require(Shared.logic.Destiny)
local DestinyData = require(Shared.data.DestinyData)
local DataService = require(script.Parent.Parent.persistence.DataService)
local LoadoutService = require(script.Parent.LoadoutService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local destiny = Destiny.new(DestinyData)

local DestinyService = {}

local function snapshot(data: DataService.PlayerData): { [string]: any }
	local store = data.destiny or {}
	local branches = {}
	for _, track in DestinyData.tracks do
		local level, into, need = destiny.levelOf(store[track.id] or 0)
		branches[track.id] = { level = level, xp = into, need = need }
	end
	local bonuses = {}
	for _, kind in DestinyData.bonusKinds do
		bonuses[kind] = destiny.bonus(store, kind)
	end
	return { branches = branches, bonuses = bonuses }
end

function DestinyService.pushInitial(player: Player)
	local data = DataService.get(player)
	if data ~= nil then
		RemoteService.push(player, "DestinyChanged", snapshot(data))
	end
end

-- Donne `amount` d'XP à une branche ; prévient le client si un niveau est gagné.
function DestinyService.award(player: Player, trackId: string, amount: number)
	local data = DataService.get(player)
	if data == nil or not destiny.has(trackId) then
		return
	end
	local store = data.destiny
	if store == nil then
		store = {}
		data.destiny = store
	end
	if destiny.add(store :: any, trackId, amount) > 0 then
		RemoteService.push(player, "DestinyChanged", snapshot(data))
	end
end

-- Action de jeu -> branche récompensée.
local ACTION_TRACK = {
	chest = "exploration",
	discover = "exploration",
	craft = "artisanat",
	forge = "forge",
	quest = "villageois",
}

function DestinyService.action(player: Player, action: string)
	local track = ACTION_TRACK[action]
	if track ~= nil then
		DestinyService.award(player, track, (DestinyData.gains :: any)[action])
	end
end

function DestinyService.start()
	RemoteService.on("GetDestinyState", function(player: Player): any
		local data = DataService.get(player)
		return if data then snapshot(data) else nil
	end)

	-- Chasse : chaque monstre tué fait monter la chasse, l'arme et les pièces d'armure portées.
	ProgressionService.onKill(function(player: Player, _monsterLevel: number)
		local data = DataService.get(player)
		if data == nil then
			return
		end
		local gain = DestinyData.gains.kill
		DestinyService.award(player, "chasse", gain)
		if data.equippedWeaponId ~= nil then
			DestinyService.award(player, "arme", gain)
			DestinyService.award(player, "maitrise_" .. LoadoutService.weaponCategory(player), gain)
		end
		local worn: { [string]: string } = data.equipment or {}
		for slot in worn do
			DestinyService.award(player, slot, gain)
		end
	end)
end

return DestinyService
