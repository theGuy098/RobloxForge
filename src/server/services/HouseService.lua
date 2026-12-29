--!strict
-- Maison personnelle et coffre (côté serveur). Le client n'envoie que des intentions : poser, retirer,
-- ranger, sortir. Le serveur relit le profil, applique HouseFlow (logique pure) et n'écrit dans le profil
-- que si l'action réussit : un refus ne modifie rien. Après chaque action, le client reçoit l'état complet
-- (HouseState) avec le motif éventuel du refus.
-- Désactivé par défaut (ServerConfig.features.house) tant qu'il n'est pas validé en Studio.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local HouseFlow = require(Shared.logic.HouseFlow)
local HousePlan = require(Shared.logic.HousePlan)
local AuditLog = require(script.Parent.AuditLog)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local TradeGel = require(script.Parent.TradeGel)

local HouseService = {}

-- Remplace le contenu de `target` par celui de `source`, sans changer la table elle-même : les autres
-- services qui gardent une référence vers data.materials ou data.storage voient la nouvelle valeur.
local function replaceContents(target: { [string]: number }, source: { [string]: number })
	for key in target do
		target[key] = nil
	end
	for key, count in source do
		target[key] = count
	end
end

-- Portefeuille construit à partir du profil. nil si le plan de maison ne se relit pas : aucune action n'est
-- alors possible, et le joueur ne perd rien (on ne réécrit jamais un plan qu'on n'a pas su lire).
local function walletOf(data: any): (HouseFlow.Wallet?, string?)
	local layout, reason = HousePlan.decode(data.house)
	if layout == nil then
		return nil, reason or Strings.get("interfaces_maison_illisible")
	end
	return {
		layout = layout,
		ecus = data.ecus,
		materials = data.materials,
		storage = data.storage,
	},
		nil
end

-- Écrit un portefeuille accepté dans le profil. N'est appelé qu'après une réussite de HouseFlow.
local function commit(data: any, after: HouseFlow.Wallet)
	data.house = HousePlan.encode(after.layout)
	data.ecus = after.ecus
	replaceContents(data.materials, after.materials)
	replaceContents(data.storage, after.storage)
end

-- Vrai si l'action prendrait des écus ou des matériaux proposés à un échange (zéro hors échange).
local function takesFrozen(player: Player, data: any, after: HouseFlow.Wallet): boolean
	if after.ecus < data.ecus and after.ecus < TradeGel.frozenEcus(player) then
		return true
	end
	for key, count in data.materials do
		local left = after.materials[key] or 0
		if left < count and left < TradeGel.frozenQuantity(player, "material:" .. key) then
			return true
		end
	end
	return false
end

-- Applique une action au profil du joueur. Renvoie nil en cas de succès, sinon le motif du refus.
local function apply(
	player: Player,
	action: string,
	run: (HouseFlow.Wallet) -> (HouseFlow.Wallet?, string?)
): string?
	local data = DataService.get(player)
	if data == nil then
		return Strings.get("interfaces_maison_profil")
	end
	local wallet, readError = walletOf(data)
	if wallet == nil then
		AuditLog.record("house_unreadable", { userId = player.UserId, reason = readError }, "warn")
		return Strings.get("interfaces_maison_illisible")
	end
	local after, reason = run(wallet)
	if after == nil then
		return reason or Strings.get("interfaces_maison_refus")
	end
	if takesFrozen(player, data, after) then
		return Strings.get("maison_refus_in_trade")
	end
	commit(data, after)
	AuditLog.record("house_" .. action, { userId = player.UserId })
	return nil
end

-- Envoie au joueur l'état de sa maison et de son coffre, avec le motif du dernier refus (absent si réussite).
-- Renvoie toujours nil : les gestionnaires de remote s'en servent comme valeur de retour.
local function push(player: Player, refusal: string?): any
	local data = DataService.get(player)
	if data == nil then
		return nil
	end
	RemoteService.push(player, "HouseState", {
		house = data.house,
		-- Copie : la table du profil ne doit pas être partagée avec le réseau.
		storage = table.clone(data.storage),
		error = refusal,
	})
	return nil
end

function HouseService.pushInitial(player: Player)
	push(player, nil)
end

function HouseService.start()
	RemoteService.on(
		"HousePlace",
		function(player: Player, itemId: string, x: number, z: number, rot: number)
			return push(
				player,
				apply(player, "place", function(wallet)
					return HouseFlow.place(wallet, itemId, { x = x, z = z }, rot)
				end)
			)
		end
	)
	RemoteService.on("HouseRemove", function(player: Player, index: number)
		return push(
			player,
			apply(player, "remove", function(wallet)
				return HouseFlow.remove(wallet, index)
			end)
		)
	end)
	RemoteService.on("StorageDeposit", function(player: Player, key: string, amount: number)
		return push(
			player,
			apply(player, "deposit", function(wallet)
				return HouseFlow.deposit(wallet, key, amount)
			end)
		)
	end)
	RemoteService.on("StorageWithdraw", function(player: Player, key: string, amount: number)
		return push(
			player,
			apply(player, "withdraw", function(wallet)
				return HouseFlow.withdraw(wallet, key, amount)
			end)
		)
	end)
end

return HouseService
