--!nocheck
-- Fait tourner un vrai service serveur sous Lune : `game`, `script`, `require`, `task` et l'horloge sont
-- remplacés par des doublures simples. Sert à jouer un parcours entier (dialogue, histoire) sans Studio.
-- Ne tourne pas dans Studio : `Harness.available` y vaut faux.

local Harness = {}

Harness.available = game == nil

-- Vector3 minimal : somme, différence, produit, longueur.
local Vector = {}
Vector.__index = function(self, key)
	if key == "Magnitude" then
		return math.sqrt(self.X ^ 2 + self.Y ^ 2 + self.Z ^ 2)
	end
	return nil
end
local function vector(x, y, z)
	return setmetatable({ X = x or 0, Y = y or 0, Z = z or 0 }, Vector)
end
Vector.__add = function(a, b)
	return vector(a.X + b.X, a.Y + b.Y, a.Z + b.Z)
end
Vector.__sub = function(a, b)
	return vector(a.X - b.X, a.Y - b.Y, a.Z - b.Z)
end
Vector.__mul = function(a, k)
	return vector(a.X * k, a.Y * k, a.Z * k)
end
Harness.vector = vector

function Harness.signal()
	local listeners = {}
	return {
		Connect = function(_, callback)
			table.insert(listeners, callback)
			return { Disconnect = function() end }
		end,
		Fire = function(_, ...)
			for _, callback in listeners do
				callback(...)
			end
		end,
	}
end

-- Joueur factice, vivant, posé en (x, y, z).
function Harness.player(userId, language)
	local root = {
		Position = vector(0, 0, 0),
		IsA = function(_, class)
			return class == "BasePart"
		end,
	}
	local attributes = { Language = language or "fr" }
	local player
	player = {
		UserId = userId,
		Name = "Joueur" .. userId,
		LocaleId = "fr-fr",
		Character = {
			FindFirstChild = function(_, name)
				return if name == "HumanoidRootPart" then root else nil
			end,
			FindFirstChildOfClass = function(_, class)
				return if class == "Humanoid" then { Health = 100 } else nil
			end,
		},
		GetAttribute = function(_, name)
			return attributes[name]
		end,
		SetAttribute = function(_, name, value)
			attributes[name] = value
		end,
		root = root,
		move = function(x, y, z)
			root.Position = vector(x, y, z)
		end,
	}
	return player
end

-- Monde de test : `mocks` associe un chemin (« src/server/services/AuditLog ») à une doublure.
function Harness.new(mocks)
	local fs = require("@lune/fs")
	local luau = require("@lune/luau")
	local world = {
		clock = 1000,
		remotes = {}, -- nom -> fonction serveur
		pushed = {}, -- { player, name, payload }
		audit = {},
		players = {},
		spawned = {},
	}
	local loaded = {}
	local playersService = {
		PlayerAdded = Harness.signal(),
		PlayerRemoving = Harness.signal(),
		GetPlayers = function()
			return world.players
		end,
	}
	world.playersService = playersService

	local all = {
		["src/server/remotes/RemoteService"] = {
			on = function(name, handler)
				assert(world.remotes[name] == nil, "remote en double : " .. name)
				world.remotes[name] = handler
			end,
			push = function(player, name, payload)
				table.insert(world.pushed, { player = player, name = name, payload = payload })
			end,
		},
		["src/server/services/AuditLog"] = {
			record = function(kind, fields, level)
				table.insert(world.audit, { kind = kind, fields = fields, level = level })
			end,
		},
	}
	for path, mock in mocks or {} do
		all[path] = mock
	end

	local node
	local function child(path, name)
		return node(path .. "/" .. name)
	end
	node = function(path)
		return setmetatable({ __path = path }, {
			__index = function(_, key)
				if key == "Parent" then
					return node((string.gsub(path, "/[^/]+$", "")))
				elseif key == "WaitForChild" or key == "FindFirstChild" then
					return function(_, name)
						return child(path, name)
					end
				end
				return child(path, key)
			end,
		})
	end

	local function load(path)
		if all[path] ~= nil then
			return all[path]
		end
		if loaded[path] ~= nil then
			return loaded[path]
		end
		local isService = string.match(path, "^src/server/services/") ~= nil
		if not isService then
			-- Données et règles pures : le vrai module, chargé par Lune.
			return require("../../" .. path)
		end
		local source = fs.readFile(path .. ".lua")
		local chunk = luau.load(source, {
			debugName = path,
			injectGlobals = true,
			environment = {
				game = {
					GetService = function(_, name)
						if name == "Players" then
							return playersService
						elseif name == "ReplicatedStorage" then
							return {
								WaitForChild = function(_, childName)
									assert(childName == "Shared", "seul Shared existe")
									return node("src/shared")
								end,
							}
						elseif name == "HttpService" then
							return {
								GenerateGUID = function()
									world.guid = (world.guid or 0) + 1
									return "guid-" .. world.guid
								end,
							}
						end
						return {
							GetTagged = function()
								return {}
							end,
						}
					end,
				},
				script = node(path),
				require = function(target)
					return load(target.__path)
				end,
				Vector3 = { new = vector, zero = vector(0, 0, 0) },
				-- Boucles de service : gardées, jamais lancées. Le test appelle les battements lui-même.
				task = {
					spawn = function(callback)
						table.insert(world.spawned, callback)
					end,
					wait = function() end,
					delay = function() end,
					defer = function() end,
				},
				os = {
					clock = function()
						return world.clock
					end,
					time = function()
						return 1800000000 + math.floor(world.clock)
					end,
				},
				warn = function(text)
					table.insert(world.audit, { kind = "warn", fields = { text = text } })
				end,
			},
		})
		local result = chunk()
		loaded[path] = result
		return result
	end

	world.load = load
	world.node = node

	-- Appelle un remote comme le ferait le client.
	function world.fire(player, name, ...)
		local handler = world.remotes[name]
		assert(handler ~= nil, "remote sans réponse : " .. name)
		return handler(player, ...)
	end
	-- Dernier message envoyé au joueur sous ce nom.
	function world.last(player, name)
		for i = #world.pushed, 1, -1 do
			local entry = world.pushed[i]
			if entry.player == player and entry.name == name then
				return entry.payload
			end
		end
		return nil
	end
	function world.audited(kind)
		for _, entry in world.audit do
			if entry.kind == kind then
				return entry
			end
		end
		return nil
	end
	return world
end

return Harness
