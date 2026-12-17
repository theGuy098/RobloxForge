--!strict
-- État du joueur côté client (progression et classes), alimenté par les événements du serveur.
-- Les pages s'abonnent avec `State.onChange` et se redessinent à chaque mise à jour.

local RemoteClient = require(script.Parent.RemoteClient)

local State = {
	player = nil :: any,
	classes = nil :: any,
	forge = nil :: any,
	destiny = nil :: any,
	crafting = nil :: any,
	-- Boutique ouverte (dernier stock reçu d'un marchand).
	shop = nil :: any,
}

local listeners: { () -> () } = {}

local function notify()
	for _, callback in listeners do
		task.spawn(callback)
	end
end

function State.onChange(callback: () -> ())
	table.insert(listeners, callback)
end

-- Recharge la photographie des classes (après une action de test qui change le délai, par exemple).
function State.refreshClasses()
	local ok, state = RemoteClient.invoke("GetClassState")
	if ok then
		State.classes = state
		notify()
	end
end

function State.start()
	RemoteClient.listen("StateChanged", function(payload: any)
		State.player = payload
		notify()
	end)
	RemoteClient.listen("ClassChanged", function(payload: any)
		State.classes = payload
		notify()
	end)
	RemoteClient.listen("DestinyChanged", function(payload: any)
		State.destiny = payload
		notify()
	end)
	RemoteClient.listen("ForgeChanged", function(payload: any)
		State.forge = payload
		notify()
	end)
	RemoteClient.listen("CraftingChanged", function(payload: any)
		State.crafting = payload
		notify()
	end)
	local okCrafting, craftingState = RemoteClient.invoke("GetCraftingState")
	if okCrafting then
		State.crafting = craftingState
	end
	local okDestiny, destinyState = RemoteClient.invoke("GetDestinyState")
	if okDestiny then
		State.destiny = destinyState
	end
	local okForge, forgeState = RemoteClient.invoke("GetForgeState")
	if okForge then
		State.forge = forgeState
	end
	local ok, player = RemoteClient.invoke("GetPlayerState")
	if ok then
		State.player = player
	end
	local okClasses, classes = RemoteClient.invoke("GetClassState")
	if okClasses then
		State.classes = classes
	end
	notify()
end

return State
