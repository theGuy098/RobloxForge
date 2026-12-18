--!strict
-- Couche Roblox des achats : branche MarketplaceService.ProcessReceipt sur la logique pure Receipt.
-- Ce service ne décide de rien : il charge l'état du joueur, demande la décision à Receipt, sauvegarde,
-- puis répond à Roblox.
--
-- Ordre impératif : PurchaseGranted n'est renvoyé qu'APRÈS la sauvegarde réussie du nouvel état. Toute erreur,
-- à n'importe quelle étape, renvoie NotProcessedYet : Roblox représentera le reçu, sans jamais accorder deux fois.
--
-- Concurrence : un verrou par joueur sérialise les reçus d'un même joueur. Sans lui, deux lectures-écritures
-- simultanées pourraient perdre l'un des deux achats.
--
-- Passes de jeu : vérifiés à la demande via UserOwnsGamePassAsync, avec un cache de 300 secondes. Une erreur
-- réseau ne compte ni comme possédé ni comme non possédé : on ne touche alors pas à l'état.
--
-- Branchement : PurchaseService.start(deps) une seule fois, depuis le serveur principal (voir
-- docs/monetisation_integration.md). Aucun produit n'est vendable tant que les productId sont vides.
--
-- Décision et ordre (PurchaseFlow) : aucune réponse « livré » sans sauvegarde confirmée.
-- deps = {
--   load = (userId) -> Receipt.State?   nil si le profil n'est pas chargé sur ce serveur
--   save = (userId, state) -> boolean    true SEULEMENT si la sauvegarde est confirmée durable
--   now = (() -> number)?                horloge injectable, os.time() par défaut
-- }

local MarketplaceService = game:GetService("MarketplaceService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local MonetisationData = require(Shared.data.MonetisationData)
local Entitlements = require(Shared.logic.Entitlements)
local Receipt = require(Shared.logic.Receipt)
local PurchaseFlow = require(Shared.logic.PurchaseFlow)
local SeasonPass = require(Shared.logic.SeasonPass)

export type Deps = {
	load: (userId: number) -> Receipt.State?,
	save: (userId: number, state: Receipt.State) -> boolean,
	now: (() -> number)?,
}

-- Durée pendant laquelle une réponse UserOwnsGamePassAsync est réutilisée, pour limiter les appels réseau.
local GAME_PASS_CACHE_SECONDS = 300

local PurchaseService = {}

local started = false
-- Joueurs dont un reçu est en cours de traitement.
local busy: { [number]: boolean } = {}
-- Cache des vérifications de passes : clé "userId:gamePassId".
local ownershipCache: { [string]: { owned: boolean, checkedAt: number } } = {}

local function acquire(userId: number)
	while busy[userId] do
		task.wait()
	end
	busy[userId] = true
end

local function release(userId: number)
	busy[userId] = nil
end

-- Traite un reçu dans le verrou du joueur. Toute exception remonte à processReceipt.
-- La décision (et donc l'ordre « sauvegarder avant de répondre ») est prise par PurchaseFlow.
local function handleReceipt(deps: Deps, receiptInfo: any): Enum.ProductPurchaseDecision
	local userId: number = receiptInfo.PlayerId
	local now = if deps.now ~= nil then deps.now() else os.time()
	local result = PurchaseFlow.run(
		deps.load(userId),
		receiptInfo,
		SeasonPass.currentSeasonId(now),
		function(newState: Receipt.State): boolean
			return deps.save(userId, newState)
		end
	)

	if result.outcome == "granted" then
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	warn(
		string.format(
			"[Achats] reçu non traité pour le produit %s : %s",
			tostring(receiptInfo.ProductId),
			result.reason
		)
	)
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

-- Point d'entrée de ProcessReceipt. Ne lève jamais d'erreur vers Roblox.
function PurchaseService.processReceipt(deps: Deps, receiptInfo: any): Enum.ProductPurchaseDecision
	if type(receiptInfo) ~= "table" or type(receiptInfo.PlayerId) ~= "number" then
		warn("[Achats] reçu sans PlayerId valide, réessai demandé")
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end

	local userId: number = receiptInfo.PlayerId
	acquire(userId)
	local ok, decision = pcall(handleReceipt, deps, receiptInfo)
	release(userId)

	if not ok then
		warn(
			"[Achats] erreur pendant le traitement d'un reçu, réessai demandé : "
				.. tostring(decision)
		)
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
	return decision
end

-- Renvoie true ou false si la propriété du passe est connue, nil si Roblox n'a pas répondu.
function PurchaseService.ownsGamePass(userId: number, gamePassId: number): boolean?
	local key = tostring(userId) .. ":" .. tostring(gamePassId)
	local now = os.time()
	local cached = ownershipCache[key]
	if cached ~= nil and now - cached.checkedAt < GAME_PASS_CACHE_SECONDS then
		return cached.owned
	end

	local ok, owned = pcall(function()
		return MarketplaceService:UserOwnsGamePassAsync(userId, gamePassId)
	end)
	if not ok or type(owned) ~= "boolean" then
		warn(
			"[Achats] vérification du passe "
				.. tostring(gamePassId)
				.. " impossible : "
				.. tostring(owned)
		)
		return nil
	end
	ownershipCache[key] = { owned = owned, checkedAt = now }
	return owned
end

-- Ajoute à l'état les passes de jeu que le joueur possède réellement. Ne retire jamais rien : un passe acheté
-- reste acquis. Renvoie l'état d'origine si rien n'a changé.
function PurchaseService.syncGamePasses(userId: number, state: Receipt.State): Receipt.State
	local entitlements = state.entitlements
	local changed = false
	for productKey, product in MonetisationData.products do
		if
			product.kind == "gamePass"
			and product.productId ~= nil
			and not Entitlements.has(entitlements, productKey)
		then
			if PurchaseService.ownsGamePass(userId, product.productId) == true then
				local granted, result = Entitlements.grant(entitlements, productKey)
				if granted then
					entitlements = result :: typeof(entitlements)
					changed = true
				else
					warn(
						"[Achats] droit de passe non accordé ("
							.. productKey
							.. ") : "
							.. tostring(result)
					)
				end
			end
		end
	end
	if not changed then
		return state
	end
	return { purchases = state.purchases, entitlements = entitlements }
end

-- Branche ProcessReceipt. Sans effet si déjà démarré : Roblox n'accepte qu'un seul gestionnaire.
function PurchaseService.start(deps: Deps)
	if started then
		return
	end
	started = true
	MarketplaceService.ProcessReceipt = function(receiptInfo)
		return PurchaseService.processReceipt(deps, receiptInfo)
	end
end

return PurchaseService
