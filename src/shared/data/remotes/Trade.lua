--!strict
-- Remotes des échanges directs entre joueurs. Module « builder » attendu par RemoteDefinitionsExtra :
-- `(validators) -> { Definition }`, avec les mêmes noms et la même forme que RemoteDefinitions.lua.
--
-- Le client n'envoie que des intentions : qui inviter, accepter ou refuser, quelle offre proposer,
-- verrouiller, confirmer ou annuler. Il n'envoie jamais d'écus ou d'objets « possédés » : le serveur
-- (TradeService) vérifie la possession à chaque étape. Les réponses des fonctions sont { ok, reason? }.

type Validator = (value: any) -> (boolean, string?)
type Definition = {
	name: string,
	kind: string,
	args: { Validator },
	rate: { capacity: number, refill: number },
}

-- Bornes des arguments. Elles protègent le serveur des valeurs aberrantes ; TradeFlow et TradeSession
-- refusent le reste (plafond de valeur, possession, nombre de lignes).
local MAX_ITEM_LINES = 12
local MAX_QUANTITY = 9999
local MAX_ECUS = 9007199254740991
local MAX_KEY_LENGTH = 64
local MAX_REQUEST_ID_LENGTH = 64
local TRADE_STEPS = { "lock", "unlock", "confirm" }

-- Liste d'objets : une table de lignes { key, quantity }, sans autre champ. Le détail (clé connue,
-- possession, plafond) est vérifié par le serveur.
local function itemList(validators: any): Validator
	local key = validators.string(1, MAX_KEY_LENGTH)
	local quantity = validators.integer(1, MAX_QUANTITY)
	return function(value: any): (boolean, string?)
		if type(value) ~= "table" then
			return false, "expected list"
		end
		local lines = 0
		for _, line in value do
			lines += 1
			if lines > MAX_ITEM_LINES then
				return false, "too many item lines"
			end
			if type(line) ~= "table" then
				return false, "expected item line"
			end
			local keyOk, keyReason = key(line.key)
			if not keyOk then
				return false, keyReason
			end
			local quantityOk, quantityReason = quantity(line.quantity)
			if not quantityOk then
				return false, quantityReason
			end
		end
		return true, nil
	end
end

return function(validators: any): { Definition }
	local ecus = validators.integer(0, MAX_ECUS)
	return {
		-- Inviter un joueur (identifiant utilisateur) à un échange (client vers serveur, fonction) : { ok, reason?, requestId? }.
		{
			name = "TradeRequest",
			kind = "function",
			args = { validators.integer(1) },
			rate = { capacity = 4, refill = 0.5 },
		},
		-- Répondre à une demande d'échange : true pour accepter, false pour refuser (client vers serveur, fonction) : { ok, reason? }.
		{
			name = "TradeRespond",
			kind = "function",
			args = { validators.string(1, MAX_REQUEST_ID_LENGTH), validators.boolean() },
			rate = { capacity = 4, refill = 0.5 },
		},
		-- Remplacer son offre (liste d'objets et écus) dans l'échange en cours (client vers serveur, fonction) : { ok, reason? }.
		{
			name = "TradeOffer",
			kind = "function",
			args = { itemList(validators), ecus },
			rate = { capacity = 8, refill = 2 },
		},
		-- Verrouiller, déverrouiller ou confirmer son offre (client vers serveur, fonction) : { ok, reason? }.
		{
			name = "TradeConfirm",
			kind = "function",
			args = { validators.oneOf(TRADE_STEPS) },
			rate = { capacity = 4, refill = 1 },
		},
		-- Annuler l'échange en cours (client vers serveur, fonction) : { ok, reason? }.
		{
			name = "TradeCancel",
			kind = "function",
			args = {},
			rate = { capacity = 2, refill = 0.5 },
		},
		-- État de l'échange et des demandes reçues (serveur vers client) : { inTrade, state, you, other, incoming }.
		{
			name = "TradeState",
			kind = "serverEvent",
			args = {},
			rate = { capacity = 4, refill = 2 },
		},
	}
end
