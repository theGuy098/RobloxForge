--!strict
-- Contrôleur client des échanges entre joueurs, sans interface : il envoie des intentions et garde en
-- mémoire le dernier état reçu (remote TradeState). Aucune règle ici : le serveur (TradeService) décide
-- de la possession, des verrous, de la confirmation et de la conclusion. L'écran est ui/pages/EchangePage.
-- Désactivé par défaut : ServerConfig.features.trade (voir docs/echanges_integration.md).

local RemoteClient = require(script.Parent.RemoteClient)

export type Item = { key: string, quantity: number, detail: any? }

export type Side = {
	items: { Item },
	ecus: number,
	locked: boolean,
	confirmed: boolean,
	name: string?,
}

export type Incoming = { requestId: string, fromUserId: number, fromName: string }

export type TradeState = {
	inTrade: boolean,
	state: string,
	you: Side?,
	other: Side?,
	incoming: { Incoming },
	-- Ce que le joueur peut proposer et ses écus (pendant un échange seulement).
	bag: { Item },
	ecus: number,
	-- « done » ou « cancelled » : issue de l'échange qui vient de se terminer.
	last: string?,
}

-- Étapes de confirmation acceptées par le serveur (remote TradeConfirm).
export type Step = "lock" | "unlock" | "confirm"

local TradeController = {}

local started = false
local current: TradeState = {
	inTrade = false,
	state = "none",
	you = nil,
	other = nil,
	incoming = {},
	bag = {},
	ecus = 0,
	last = nil,
}
local listeners: { (TradeState) -> () } = {}

-- État reçu du serveur. Un champ absent ou de mauvais type retombe sur sa valeur neutre.
local function applyPayload(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local incoming: { Incoming } = {}
	if type(payload.incoming) == "table" then
		for _, request in payload.incoming do
			if type(request) == "table" and type(request.requestId) == "string" then
				table.insert(incoming, {
					requestId = request.requestId,
					fromUserId = if type(request.fromUserId) == "number"
						then request.fromUserId
						else 0,
					fromName = if type(request.fromName) == "string" then request.fromName else "",
				})
			end
		end
	end
	current = {
		inTrade = payload.inTrade == true,
		state = if type(payload.state) == "string" then payload.state else "none",
		you = if type(payload.you) == "table" then payload.you else nil,
		other = if type(payload.other) == "table" then payload.other else nil,
		incoming = incoming,
		bag = if type(payload.bag) == "table" then payload.bag else {},
		ecus = if type(payload.ecus) == "number" then payload.ecus else 0,
		last = if type(payload.last) == "string" then payload.last else nil,
	}
	for _, listener in listeners do
		pcall(listener, current)
	end
end

-- Appelle un remote d'échange. Renvoie (ok, raison) ; « no_answer » si le serveur ne répond pas.
local function request(name: string, ...: any): (boolean, string?)
	local called, sent, response = pcall(RemoteClient.invoke, name, ...)
	if not called or not sent or type(response) ~= "table" then
		return false, "no_answer"
	end
	return response.ok == true, response.reason
end

-- Dernier état connu de l'échange, tel que renvoyé par le serveur. Lecture seule.
function TradeController.state(): TradeState
	return current
end

-- Abonnement aux changements d'état (l'écran se redessine).
function TradeController.onChanged(callback: (TradeState) -> ())
	table.insert(listeners, callback)
end

-- Demande un échange au joueur de cet identifiant utilisateur. Renvoie (ok, raison).
function TradeController.requestTrade(targetUserId: number): (boolean, string?)
	return request("TradeRequest", targetUserId)
end

-- Répond à une demande reçue.
function TradeController.respond(requestId: string, accept: boolean): (boolean, string?)
	return request("TradeRespond", requestId, accept)
end

-- Remplace son offre. `items` : liste de { key, quantity } ; `ecus` : écus proposés.
function TradeController.setOffer(items: { Item }, ecus: number): (boolean, string?)
	return request("TradeOffer", items, ecus)
end

function TradeController.lock(): (boolean, string?)
	return request("TradeConfirm", "lock")
end

function TradeController.unlock(): (boolean, string?)
	return request("TradeConfirm", "unlock")
end

function TradeController.confirm(): (boolean, string?)
	return request("TradeConfirm", "confirm")
end

function TradeController.cancel(): (boolean, string?)
	return request("TradeCancel")
end

-- Une demande d'échange s'annonce par une bulle ; accepter ouvre la page Échange.
local function announceRequests()
	local ok, bubble = pcall(function()
		return require(script.Parent.Parent.ui.AvisBulle)
	end)
	if not ok then
		warn("[RobloxForge] TradeController : " .. tostring(bubble))
		return
	end
	local PageManager = require(script.Parent.Parent.ui.PageManager)
	local Strings = require(game:GetService("ReplicatedStorage").Shared.data.Strings)
	local seen: { [string]: true } = {}
	TradeController.onChanged(function(state: TradeState)
		local still: { [string]: true } = {}
		for _, demand in state.incoming do
			local requestId = demand.requestId
			still[requestId] = true
			if seen[requestId] then
				continue
			end
			local name = if demand.fromName ~= ""
				then demand.fromName
				else Strings.get("groupe_joueur")
			bubble.push({
				id = "echange:" .. requestId,
				text = Strings.get("echange_demande", name),
				accept = function()
					task.spawn(function()
						if TradeController.respond(requestId, true) then
							PageManager.open("echange")
						end
					end)
				end,
				refuse = function()
					task.spawn(TradeController.respond, requestId, false)
				end,
			})
		end
		for requestId in seen do
			if not still[requestId] then
				bubble.remove("echange:" .. requestId)
			end
		end
		seen = still
	end)
end

function TradeController.start()
	assert(not started, "TradeController already started")
	started = true
	announceRequests()

	local listening, connection = pcall(RemoteClient.listen, "TradeState", applyPayload)
	if not listening or connection == nil then
		warn("[RobloxForge] TradeController : remote TradeState indisponible")
	end
end

return TradeController
