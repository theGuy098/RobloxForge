--!strict
-- Registre local des sessions de profil d'un serveur : une seule session par joueur à la fois.
-- Le verrou entre serveurs est fourni par ProfileStore ; ce registre protège contre
-- les chargements concurrents sur le même serveur (reconnexion rapide, double événement).

export type State = "loading" | "active"

export type Registry = {
	begin: (self: Registry, userId: number) -> boolean,
	activate: (self: Registry, userId: number) -> boolean,
	release: (self: Registry, userId: number) -> boolean,
	stateOf: (self: Registry, userId: number) -> State?,
	count: (self: Registry) -> number,
}

local SessionRegistry = {}

function SessionRegistry.new(): Registry
	local states: { [number]: State } = {}
	local registry = {} :: Registry

	-- Réserve la session. Refuse si une session existe déjà pour ce joueur.
	function registry.begin(_: Registry, userId: number): boolean
		if states[userId] ~= nil then
			return false
		end
		states[userId] = "loading"
		return true
	end

	function registry.activate(_: Registry, userId: number): boolean
		if states[userId] ~= "loading" then
			return false
		end
		states[userId] = "active"
		return true
	end

	function registry.release(_: Registry, userId: number): boolean
		if states[userId] == nil then
			return false
		end
		states[userId] = nil
		return true
	end

	function registry.stateOf(_: Registry, userId: number): State?
		return states[userId]
	end

	function registry.count(_: Registry): number
		local n = 0
		for _ in states do
			n += 1
		end
		return n
	end

	return registry
end

return SessionRegistry
