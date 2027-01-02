--!strict
-- Grands chantiers côté serveur : dons atomiques (vérifiés, retirés du sac, puis ajoutés à l'état du monde),
-- travail, caisses à transporter, plaque. Rien tant que `start` n'est pas appelé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ChantierData = require(Shared.data.ChantierData)
local Chantier = require(Shared.logic.Chantier)
local Region = require(Shared.logic.Region)
local AuditLog = require(script.Parent.AuditLog)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local TradeGel = require(script.Parent.TradeGel)

export type Deps = {
	-- L'état du monde (WorldStateService ou un équivalent).
	world: any,
	-- Sac du joueur : { [id] = quantité }, source "materials" ou "consumables" ; nil si profil absent.
	bag: (player: Player, source: string) -> { [string]: number }?,
	-- Retire tout ou rien ; faux si le profil refuse (rien n'est alors retiré).
	take: (player: Player, source: string, ops: { any }) -> boolean,
	positionOf: ((player: Player) -> Vector3?)?,
	isOpen: ((player: Player, chantierId: string) -> boolean)?,
}

local ChantierService = {}

-- Écriture avancée après un don, au plus une fois par ce délai (limite la perte en cas d'arrêt brutal).
local FLUSH_AFTER_GIFT = 15

local deps: Deps? = nil
local carried: { [Player]: { chantier: string, x: number, z: number } } = {}
local lastFlush = 0

local function positionOf(injected: Deps, player: Player): Vector3?
	if injected.positionOf ~= nil then
		return injected.positionOf(player)
	end
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	return if root ~= nil then root.Position else nil
end

local function near(position: Vector3?, x: number, z: number, reach: number): boolean
	return position ~= nil and (position.X - x) ^ 2 + (position.Z - z) ^ 2 <= reach * reach
end

function ChantierService.progress(chantierId: string): any
	local injected = deps
	return Chantier.progress(chantierId, function(needKey)
		if injected == nil then
			return 0
		end
		return injected.world.total("chantiers", Chantier.counterKey(chantierId, needKey))
	end)
end

-- Vérifications communes à toute contribution ; rend le chantier.
local function check(player: Player, chantierId: string): (any, string?)
	local injected = deps
	if injected == nil then
		return nil, "closed"
	end
	local chantier = Chantier.get(chantierId)
	if chantier == nil then
		return nil, "unknown"
	end
	local open = not chantier.lockedByStory
	if injected.isOpen ~= nil then
		open = injected.isOpen(player, chantierId)
	end
	if not open then
		return nil, "locked"
	end
	-- Sans lecture du total, on ne sait pas si le chantier est fini : rien n'est pris.
	if not injected.world.loaded("chantiers") then
		return nil, "unavailable"
	end
	if not near(positionOf(injected, player), chantier.x, chantier.z, ChantierData.REACH) then
		return nil, "too_far"
	end
	return chantier, nil
end

local function record(player: Player, chantierId: string, needKey: string, gift: any)
	local world = (deps :: Deps).world
	world.add("chantiers", Chantier.counterKey(chantierId, needKey), gift.accepted)
	world.add("plaque", `p:{chantierId}:{player.UserId}`, gift.points)
	AuditLog.record(
		"chantier_gift",
		{ userId = player.UserId, chantier = chantierId, need = needKey, amount = gift.accepted },
		"info"
	)
	if os.clock() - lastFlush >= FLUSH_AFTER_GIFT then
		lastFlush = os.clock()
		task.spawn(world.flush, "chantiers")
	end
end

function ChantierService.give(
	player: Player,
	chantierId: string,
	needKey: string,
	itemId: string,
	amount: number
): any
	local chantier, reason = check(player, chantierId)
	if chantier == nil then
		return { ok = false, reason = reason }
	end
	local injected = deps :: Deps
	local inTrade = false
	local gift, why = Chantier.donate(chantierId, needKey, itemId, amount, {
		bag = function(source: string)
			return injected.bag(player, source)
		end,
		take = function(source: string, ops: { any }): boolean
			-- Ce qui est proposé à un échange ne part pas au chantier.
			local kind = if source == "consumables" then "consumable" else "material"
			local held = TradeGel.frozenQuantity(player, `{kind}:{itemId}`)
			local bag = injected.bag(player, source)
			if held > 0 and (bag == nil or (bag[itemId] or 0) - held < ops[1].amount) then
				inTrade = true
				return false
			end
			return injected.take(player, source, ops)
		end,
		read = function(key: string): number
			return injected.world.total("chantiers", Chantier.counterKey(chantierId, key))
		end,
	})
	if gift == nil then
		return { ok = false, reason = if inTrade then "in_trade" else why }
	end
	record(player, chantierId, needKey, gift)
	return { ok = true, accepted = gift.accepted }
end

local function effort(player: Player, chantierId: string, needKey: string, units: number): any
	local gift, why =
		Chantier.planEffort(chantierId, needKey, units, ChantierService.progress(chantierId))
	if gift == nil then
		return { ok = false, reason = why }
	end
	record(player, chantierId, needKey, gift)
	return { ok = true, accepted = gift.accepted }
end

function ChantierService.work(player: Player, chantierId: string): any
	local chantier, reason = check(player, chantierId)
	if chantier == nil then
		return { ok = false, reason = reason }
	end
	return effort(player, chantierId, "travail", ChantierData.WORK_UNITS)
end

function ChantierService.crate(player: Player, chantierId: string, action: string): any
	local injected = deps
	local chantier = Chantier.get(chantierId)
	if injected == nil or chantier == nil then
		return { ok = false, reason = "unknown" }
	end
	if action == "prendre" then
		local position = positionOf(injected, player)
		local town = if position ~= nil then Region.townAt(position.X, position.Z) else nil
		if town == nil or Chantier.transportUnits(town.x, town.z, chantierId) < 1 then
			return { ok = false, reason = "not_here" }
		end
		carried[player] = { chantier = chantierId, x = town.x, z = town.z }
		return { ok = true }
	end
	local crate = carried[player]
	if crate == nil or crate.chantier ~= chantierId then
		return { ok = false, reason = "no_crate" }
	end
	local site, reason = check(player, chantierId)
	if site == nil then
		return { ok = false, reason = reason }
	end
	carried[player] = nil
	return effort(
		player,
		chantierId,
		"transport",
		Chantier.transportUnits(crate.x, crate.z, chantierId)
	)
end

function ChantierService.info(_player: Player, chantierId: string): any
	local injected = deps
	if injected == nil or Chantier.get(chantierId) == nil then
		return { ok = false, reason = "unknown" }
	end
	injected.world.refresh("plaque")
	local top, others = Chantier.plaque(injected.world.entries("plaque", `p:{chantierId}:`))
	return {
		ok = true,
		progress = ChantierService.progress(chantierId),
		plaque = { top = top, others = others },
	}
end

-- Ce que l'écran montre à ce joueur seulement : ouvert ou non, sur place, caisse, dons possibles.
function ChantierService.mine(player: Player, chantierId: string): any
	local injected = deps
	local chantier = Chantier.get(chantierId)
	if injected == nil or chantier == nil then
		return nil
	end
	local position = positionOf(injected, player)
	local town = if position ~= nil then Region.townAt(position.X, position.Z) else nil
	local open = not chantier.lockedByStory
	if injected.isOpen ~= nil then
		open = injected.isOpen(player, chantierId)
	end
	local bags = {}
	for _, source in { "materials", "consumables" } do
		bags[source] = injected.bag(player, source) or {}
	end
	local crate = carried[player]
	return {
		open = open,
		here = near(position, chantier.x, chantier.z, ChantierData.REACH),
		crate = crate ~= nil and crate.chantier == chantierId,
		canTake = town ~= nil and Chantier.transportUnits(town.x, town.z, chantierId) >= 1,
		offers = Chantier.offers(chantierId, ChantierService.progress(chantierId), bags),
	}
end

function ChantierService.start(injected: Deps?)
	if deps ~= nil or injected == nil then
		return -- sans accès au sac ni à l'état du monde, le service reste éteint
	end
	deps = injected
	-- La plaque est lue à la demande, au plus une fois toutes les cinq minutes.
	local plaqueAt, cached = {}, {}
	RemoteService.on("ChantierInfo", function(player: Player, id: string)
		if os.clock() - (plaqueAt[id] or -math.huge) >= 300 or cached[id] == nil then
			plaqueAt[id] = os.clock()
			cached[id] = ChantierService.info(player, id)
		end
		local result = table.clone(cached[id])
		if result.ok then
			result.progress = ChantierService.progress(id)
			result.mine = ChantierService.mine(player, id)
		end
		return result
	end)
	RemoteService.on("ChantierGive", ChantierService.give)
	RemoteService.on("ChantierWork", ChantierService.work)
	RemoteService.on("ChantierCrate", ChantierService.crate)
	Players.PlayerRemoving:Connect(function(player)
		carried[player] = nil
	end)
end

return ChantierService
