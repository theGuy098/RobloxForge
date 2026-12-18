--!strict
-- Contrôleur client des échanges entre joueurs, sans interface : il envoie des intentions et garde en
-- mémoire le dernier état reçu (remote TradeState). Aucune règle ici : le serveur (TradeService) décide
-- de la possession, des verrous, de la confirmation et de la conclusion. L'écran viendra plus tard.
-- Désactivé par défaut : ServerConfig.features.trade (voir docs/echanges_integration.md).

local RemoteClient = require(script.Parent.RemoteClient)

export type Item = { key: string, quantity: number }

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
}

-- Étapes de confirmation acceptées par le serveur (remote TradeConfirm).
export type Step = "lock" | "unlock" | "confirm"

local TradeController = {}

local started = false
local current: TradeState =
	{ inTrade = false, state = "none", you = nil, other = nil, incoming = {} }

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
	}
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

function TradeController.start()
	assert(not started, "TradeController already started")
	started = true

	local listening, connection = pcall(RemoteClient.listen, "TradeState", applyPayload)
	if not listening or connection == nil then
		warn("[RobloxForge] TradeController : remote TradeState indisponible")
	end
end

return TradeController
