--!strict
-- Côté client : reçoit l'état de la maison et du coffre (HouseState) et envoie des intentions (poser,
-- retirer, ranger, sortir). Aucune interface ici : un écran s'abonne via onState. C'est le serveur qui
-- décide de tout ; le client ne fait jamais confiance à son propre affichage.
-- Chaque appel aux remotes et chaque callback passent par pcall : une erreur n'interrompt jamais le jeu.

local RemoteClient = require(script.Parent.RemoteClient)

local HouseController = {}

export type HouseState = {
	-- Plan de la maison (texte HousePlan.encode).
	house: string,
	-- Coffre : quantité par objet.
	storage: { [string]: number },
	-- Motif du refus de la dernière action, absent si elle a réussi.
	error: string?,
}

local state: HouseState? = nil
local callbacks: { (HouseState) -> any } = {}
local started = false

-- Vrai si la valeur est un nombre fini positif ou nul : une quantité aberrante est ignorée.
local function isCount(value: any): boolean
	return typeof(value) == "number" and value == value and value >= 0 and value < math.huge
end

-- Convertit la charge utile reçue. Une ligne mal formée ne remplace pas l'état précédent.
local function toState(payload: any): HouseState?
	if typeof(payload) ~= "table" or typeof(payload.house) ~= "string" then
		return nil
	end
	if typeof(payload.storage) ~= "table" then
		return nil
	end
	local storage: { [string]: number } = {}
	for key, count in payload.storage do
		if typeof(key) == "string" and key ~= "" and isCount(count) then
			storage[key] = count
		end
	end
	local refusal = if typeof(payload.error) == "string" then payload.error else nil
	return { house = payload.house, storage = storage, error = refusal }
end

local function notify(payload: HouseState)
	for _, callback in callbacks do
		pcall(callback, payload)
	end
end

-- Abonne un écran aux changements d'état. Renvoie la fonction qui se désabonne.
function HouseController.onState(callback: (HouseState) -> ()): () -> ()
	table.insert(callbacks, callback)
	return function()
		local index = table.find(callbacks, callback)
		if index ~= nil then
			table.remove(callbacks, index)
		end
	end
end

-- Dernier état reçu du serveur, nil tant qu'il n'a rien envoyé.
function HouseController.getState(): HouseState?
	return state
end

-- Démarre l'écoute de HouseState. RemoteClient.listen attend l'apparition du remote ; l'appelant
-- (le démarrage du client) ne doit donc pas attendre.
function HouseController.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		local ok, err = pcall(function()
			RemoteClient.listen("HouseState", function(payload: any)
				local nextState = toState(payload)
				if nextState ~= nil then
					state = nextState
					notify(nextState)
				end
			end)
		end)
		if not ok then
			warn("[HouseController] écoute de HouseState impossible : " .. tostring(err))
		end
	end)
end

-- Chaque intention renvoie seulement si le message a bien été envoyé. Le résultat réel arrive
-- ensuite dans HouseState (avec le motif éventuel de refus).
function HouseController.place(itemId: string, x: number, z: number, rot: number): boolean
	local ok, sent = pcall(RemoteClient.fire, "HousePlace", itemId, x, z, rot)
	return ok and sent == true
end

function HouseController.remove(index: number): boolean
	local ok, sent = pcall(RemoteClient.fire, "HouseRemove", index)
	return ok and sent == true
end

function HouseController.deposit(key: string, amount: number): boolean
	local ok, sent = pcall(RemoteClient.fire, "StorageDeposit", key, amount)
	return ok and sent == true
end

function HouseController.withdraw(key: string, amount: number): boolean
	local ok, sent = pcall(RemoteClient.fire, "StorageWithdraw", key, amount)
	return ok and sent == true
end

return HouseController
