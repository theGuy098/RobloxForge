--!strict
-- Panneau du destin côté serveur : donne de l'XP de branche selon les actions du joueur
-- (chasse, coffres, exploration, forge, artisanat, quêtes de villageois, arme et armures portées),
-- et envoie l'état au client, y compris les bonus de la spécialisation choisie.
-- Les bonus de branche sont appliqués par ProgressionService / CombatService. Les bonus de spécialisation
-- sont calculés ici par `Destiny` (qui délègue à DestinyBalance) et remontent dans l'état du panneau.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Destiny = require(Shared.logic.Destiny)
local DestinyBalance = require(Shared.logic.DestinyBalance)
local DestinyData = require(Shared.data.DestinyData)
local DestinyTuning = require(Shared.data.DestinyTuning)
local DataService = require(script.Parent.Parent.persistence.DataService)
local LoadoutService = require(script.Parent.LoadoutService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local SuccesEnvois = require(script.Parent.SuccesEnvois)

-- Un seul point d'entrée : `destiny` porte à la fois la progression des branches et le calcul de la
-- spécialisation. ProgressionService garde sa propre instance (sans calcul de spécialisation).
local destiny = Destiny.new(DestinyData, DestinyBalance.new(DestinyTuning))

local DestinyService = {}

-- Bonus de la spécialisation du profil, ou nil et la raison (« no_specialization » pour un joueur sans choix).
function DestinyService.specializationBonuses(
	data: DataService.PlayerData
): ({ [string]: number }?, string?)
	return destiny.specializationBonuses(data :: any)
end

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
	local specBonuses, specReason = DestinyService.specializationBonuses(data)
	return {
		branches = branches,
		bonuses = bonuses,
		-- `reason` n'est renseigné que si la spécialisation n'a pas pu être calculée (données refusées).
		specialization = {
			id = data.specialization,
			bonuses = specBonuses,
			reason = if specBonuses == nil and specReason ~= "no_specialization"
				then specReason
				else nil,
		},
	}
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
	pcall(SuccesEnvois.cumuler, player, "destinyXp", amount)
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
