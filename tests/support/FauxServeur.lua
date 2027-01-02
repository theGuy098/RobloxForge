--!nocheck
-- Un petit serveur Roblox pour Lune : lance les VRAIS services de src/server avec plusieurs joueurs, une horloge que
-- le test avance, et des doubles pour ce qui n'est pas testé. Les signaux de mort arrivent en différé, comme en jeu.
-- `Faux.monde({ doubles = { NomDuService = table } })`. Ni physique, ni réseau, ni ProfileStore.
local fs = (require :: any)("@lune/fs")
local luau = (require :: any)("@lune/luau")
local roblox = (require :: any)("@lune/roblox")

local Vector3, CFrame = roblox.Vector3, roblox.CFrame
local Faux = { Vector3 = Vector3, CFrame = CFrame }

local function signal()
	local list = {}
	local event = {}
	function event:Connect(callback)
		local entry = { callback = callback }
		table.insert(list, entry)
		return {
			Disconnect = function()
				local at = table.find(list, entry)
				if at then
					table.remove(list, at)
				end
			end,
		}
	end
	function event:Fire(...)
		for _, entry in table.clone(list) do
			entry.callback(...)
		end
	end
	return event
end

local PARTS = { Part = true, SpawnLocation = true, MeshPart = true }
local methods = {}
-- Données cachées de chaque fausse instance.
local store = setmetatable({}, { __mode = "k" })

-- Instances : propriétés libres, arbre, attributs.
local function create(class)
	local hidden = { children = {}, attributes = {}, values = { ClassName = class, Name = class } }
	local values = hidden.values
	if PARTS[class] then
		hidden.position = Vector3.zero
		hidden.rotation = CFrame.new()
		values.Size = Vector3.new(2, 2, 1)
		values.AssemblyLinearVelocity = Vector3.zero
		values.Destroying = signal()
	elseif class == "ProximityPrompt" then
		values.Triggered = signal()
	end
	local proxy
	proxy = setmetatable({}, {
		__index = function(_, key)
			if key == "Parent" then
				return hidden.parent
			elseif key == "Position" and hidden.position then
				return hidden.position
			elseif key == "CFrame" and hidden.position then
				return CFrame.new(hidden.position) * hidden.rotation
			elseif hidden.get and hidden.get[key] then
				return hidden.get[key]()
			end
			local value = values[key]
			if value ~= nil then
				return value
			end
			if methods[key] then
				return methods[key]
			end
			for _, child in hidden.children do
				if child.Name == key then
					return child
				end
			end
			return nil
		end,
		__newindex = function(_, key, value)
			if key == "Parent" then
				if hidden.parent then
					local siblings = store[hidden.parent].children
					local at = table.find(siblings, proxy)
					if at then
						table.remove(siblings, at)
					end
				end
				hidden.parent = value
				if value and store[value] then
					table.insert(store[value].children, proxy)
				end
			elseif key == "Position" then
				hidden.position = value
			elseif key == "CFrame" then
				hidden.position = value.Position
				hidden.rotation = value - value.Position
			elseif hidden.set and hidden.set[key] then
				hidden.set[key](value)
			else
				values[key] = value
			end
		end,
	})
	store[proxy] = hidden
	return proxy
end

function methods:FindFirstChild(name, deep)
	for _, child in store[self].children do
		if child.Name == name then
			return child
		end
		local inside = deep and child:FindFirstChild(name, true)
		if inside then
			return inside
		end
	end
	return nil
end
function methods:WaitForChild(name)
	return self:FindFirstChild(name)
end
function methods:IsA(class)
	return self.ClassName == class or (class == "BasePart" and PARTS[self.ClassName] == true)
end
function methods:FindFirstChildOfClass(class)
	for _, child in store[self].children do
		if child.ClassName == class then
			return child
		end
	end
	return nil
end
function methods:FindFirstChildWhichIsA(class, deep)
	for _, child in store[self].children do
		if child:IsA(class) then
			return child
		end
		local inside = deep and child:FindFirstChildWhichIsA(class, true)
		if inside then
			return inside
		end
	end
	return nil
end
function methods:GetChildren()
	return table.clone(store[self].children)
end
function methods:GetDescendants()
	local list = {}
	for _, child in store[self].children do
		table.insert(list, child)
		for _, inside in child:GetDescendants() do
			table.insert(list, inside)
		end
	end
	return list
end
function methods:IsDescendantOf(other)
	local up = self.Parent
	while up do
		if up == other then
			return true
		end
		up = up.Parent
	end
	return false
end
function methods:SetAttribute(name, value)
	local hidden = store[self]
	local changed = hidden.attributes[name] ~= value
	hidden.attributes[name] = value
	local event = hidden.signals and hidden.signals[name]
	if changed and event then
		event:Fire()
	end
end
function methods:GetAttributeChangedSignal(name)
	local hidden = store[self]
	hidden.signals = hidden.signals or {}
	hidden.signals[name] = hidden.signals[name] or signal()
	return hidden.signals[name]
end
function methods:GetAttribute(name)
	return store[self].attributes[name]
end
function methods:Destroy()
	self.Parent = nil
end
local function pivotPart(instance)
	return if store[instance].position
		then instance
		else instance:FindFirstChild("HumanoidRootPart")
end
function methods:PivotTo(cframe)
	pivotPart(self).CFrame = cframe
end
function methods:GetPivot()
	return pivotPart(self).CFrame
end
function methods:Clone()
	local copy = create(self.ClassName)
	copy.Name = self.Name
	if store[self].position then
		copy.CFrame = self.CFrame
	end
	for _, child in store[self].children do
		child:Clone().Parent = copy
	end
	return copy
end

-- Le monde ---------------------------------------------------------------------

function Faux.monde(options)
	options = options or {}
	local monde = { clock = 1000, unix = 1800000000, pushes = {}, journal = {}, players = {} }
	local waiting, services, handlers, tagged = {}, {}, {}, {}

	local function resume(thread, ...)
		local ok, err = coroutine.resume(thread, ...)
		if not ok then
			error("fil en erreur : " .. tostring(err), 0)
		end
	end
	local function later(seconds, callback, ...)
		local args = table.pack(...)
		table.insert(waiting, {
			at = monde.clock + (seconds or 0),
			run = function()
				resume(coroutine.create(callback), table.unpack(args, 1, args.n))
			end,
		})
	end
	local task = {
		spawn = function(callback, ...)
			local thread = if type(callback) == "thread"
				then callback
				else coroutine.create(callback)
			resume(thread, ...)
			return thread
		end,
		defer = function(callback, ...)
			later(0, callback, ...)
		end,
		delay = later,
		wait = function(seconds)
			local thread, from = coroutine.running(), monde.clock
			table.insert(waiting, {
				at = monde.clock + (seconds or 0.03),
				run = function()
					resume(thread, monde.clock - from)
				end,
			})
			return coroutine.yield()
		end,
	}

	local heartbeat = signal()
	-- Avance le temps par pas de `dt`.
	function monde.avance(seconds, dt)
		dt = dt or 0.1
		for _ = 1, math.max(1, math.floor(seconds / dt + 0.5)) do
			monde.clock += dt
			monde.unix += dt
			local due, rest = {}, {}
			for _, entry in waiting do
				table.insert(if entry.at <= monde.clock + 1e-9 then due else rest, entry)
			end
			waiting = rest
			for _, entry in due do
				entry.run()
			end
			heartbeat:Fire(dt)
		end
	end

	local workspace = create("Workspace")
	workspace.Raycast = function()
		return monde.mur
	end
	local closers = {}
	local Players = create("Players")
	Players.PlayerAdded, Players.PlayerRemoving = signal(), signal()
	Players.GetPlayers = function()
		return table.clone(monde.players)
	end
	Players.GetPlayerByUserId = function(_, id)
		for _, player in monde.players do
			if player.UserId == id then
				return player
			end
		end
		return nil
	end
	local guid = 0
	local function node(path)
		return setmetatable({ path = path }, {
			__index = function(_, key)
				if key == "Parent" then
					return node(string.match(path, "^(.*)/[^/]*$"))
				elseif key == "WaitForChild" or key == "FindFirstChild" then
					return function(_, name)
						return node(path .. "/" .. name)
					end
				end
				return node(path .. "/" .. key)
			end,
		})
	end
	local simple = {
		Players = Players,
		Workspace = workspace,
		RunService = { Heartbeat = heartbeat },
		ReplicatedStorage = {
			WaitForChild = function()
				return node("src/shared")
			end,
			FindFirstChild = function()
				return nil
			end,
		},
		HttpService = {
			JSONEncode = function()
				return ""
			end,
			GenerateGUID = function()
				guid += 1
				return "guid" .. guid
			end,
		},
		CollectionService = {
			AddTag = function(_, instance, tag)
				tagged[tag] = tagged[tag] or {}
				table.insert(tagged[tag], instance)
			end,
			GetTagged = function(_, tag)
				local list = {}
				for _, instance in tagged[tag] or {} do
					if instance.Parent ~= nil then
						table.insert(list, instance)
					end
				end
				return list
			end,
		},
	}
	-- Services en plus, pour les essais qui lancent le monde (Lighting, Debris...).
	for name, service in options.services or {} do
		simple[name] = service
	end
	local game = {
		JobId = "essai",
		GetService = function(_, name)
			return simple[name] or error("service absent du faux serveur : " .. name)
		end,
		BindToClose = function(_, callback)
			table.insert(closers, callback)
		end,
	}

	-- Doubles par défaut : tout ce qui touche à la sauvegarde, aux remotes et aux effets.
	local ready, leaving = {}, {}
	local function nothing() end
	monde.profils = {}
	local doubles = {
		AuditLog = {
			record = function(kind, payload, level)
				table.insert(monde.journal, { kind = kind, payload = payload, level = level })
			end,
		},
		DataService = {
			get = function(player)
				return monde.profils[player]
			end,
			flush = function()
				return true
			end,
		},
		PlayerService = {
			onReady = function(callback)
				table.insert(ready, callback)
			end,
			onLeaving = function(callback)
				table.insert(leaving, callback)
			end,
			setHolder = function(holder)
				monde.holder = holder
			end,
		},
		RemoteService = {
			on = function(name, handler)
				assert(handlers[name] == nil, "remote déjà branché : " .. name)
				handlers[name] = handler
			end,
			push = function(player, name, payload)
				table.insert(monde.pushes, { player = player, name = name, payload = payload })
			end,
		},
		VfxService = { broadcast = nothing },
		ProgressionService = {
			levelOf = function(player)
				local data = monde.profils[player]
				return if data then data.level else 0
			end,
			referenceDamage = function()
				return 100
			end,
			destinyBonus = function()
				return 0
			end,
			damageOf = function()
				return 100
			end,
			weaponFactor = function()
				return 1
			end,
			weaponEffects = function()
				return { critique = 0, recul = 1, eblouir = 1 }
			end,
			snapshotOf = function()
				return { values = {} }
			end,
			pushInitial = nothing,
		},
		ForgeService = { pushInitial = nothing },
		CraftingService = { pushInitial = nothing },
		GameEvents = { emit = nothing, quest = nothing },
		LoadoutService = {
			weaponCategory = function()
				return "epees"
			end,
			carry = nothing,
		},
		PartyService = {
			groupIdOf = function(id)
				return monde.groupes and monde.groupes[id]
			end,
		},
		AntiCheatService = {
			grantGrace = function()
				return true
			end,
		},
		SafeTeleport = {
			move = function(player, x, z)
				if player.Character == nil then
					return false
				end
				player.Character:PivotTo(CFrame.new(x, 100, z))
				return true
			end,
		},
	}
	for name, double in options.doubles or {} do
		doubles[name] = double
	end

	local env
	local function demander(target)
		local path = target.path
		local name = string.match(path, "([^/]+)$")
		if services[path] then
			return services[path]
		elseif options.partages and options.partages[name] then
			return options.partages[name] -- module partagé remplacé (ex. ce qui construit des pièces)
		elseif options.doubles and options.doubles[name] then
			-- Un double demandé par le test l'emporte aussi sur un module partagé (ceux qui veulent Color3).
			return options.doubles[name]
		elseif string.sub(path, 1, 11) == "src/shared/" then
			return (require :: any)("../../" .. path)
		elseif doubles[name] then
			return doubles[name]
		end
		local own = setmetatable({ script = node(path), require = demander }, { __index = env })
		services[path] = luau.load(luau.compile(fs.readFile(path .. ".lua")), {
			debugName = path,
			environment = own,
			injectGlobals = false,
		})()
		return services[path]
	end
	env = setmetatable({
		game = game,
		workspace = workspace,
		task = task,
		os = {
			clock = function()
				return monde.clock
			end,
			time = function()
				return math.floor(monde.unix)
			end,
		},
		Instance = { new = create },
		ColorSequence = {
			new = function()
				return {}
			end,
		},
		NumberSequence = {
			new = function()
				return {}
			end,
		},
		NumberRange = {
			new = function()
				return {}
			end,
		},
		Vector3 = Vector3,
		CFrame = CFrame,
		Color3 = roblox.Color3,
		UDim2 = roblox.UDim2,
		Enum = roblox.Enum,
		RaycastParams = {
			new = function()
				return {}
			end,
		},
		Random = {
			new = function()
				return {
					NextNumber = function()
						return if monde.hasard then monde.hasard() else 0.5
					end,
					NextInteger = function(_, low)
						return low
					end,
				}
			end,
		},
		print = nothing,
		warn = function(message)
			table.insert(monde.journal, { kind = "warn", payload = message })
		end,
	}, { __index = getfenv() })

	function monde.service(name)
		return demander(node("src/server/services/" .. name))
	end
	monde.workspace, monde.create, monde.collection = workspace, create, simple.CollectionService

	-- Pièce posée dans le monde, avec une étiquette.
	function monde.piece(name, tag, x, y, z)
		local part = create("Part")
		part.Name = name
		part.Position = Vector3.new(x, y, z)
		part.Parent = workspace
		simple.CollectionService:AddTag(part, tag)
		return part
	end

	-- Personnage neuf au point donné ; `Died` part au pas suivant, comme avec les signaux différés de Roblox.
	function monde.personnage(player, x, y, z)
		local character = create("Model")
		character.Name = player.Name
		local root = create("Part")
		root.Name = "HumanoidRootPart"
		root.Position = Vector3.new(x, y, z)
		root.Parent = character
		local humanoid = create("Humanoid")
		local health, died = 100, signal()
		humanoid.Died = died
		humanoid.MaxHealth = 100
		humanoid.WalkSpeed = 16
		humanoid.TakeDamage = function(self, amount)
			self.Health -= amount
		end
		local hidden = store[humanoid]
		hidden.get = {
			Health = function()
				return health
			end,
		}
		hidden.set = {
			Health = function(value)
				local before = health
				health = math.clamp(value, 0, 100)
				if before > 0 and health <= 0 then
					later(0.05, function()
						died:Fire()
					end)
				end
			end,
		}
		humanoid.Parent = character
		character.Parent = workspace
		player.Character = character
		player.CharacterAdded:Fire(character)
		return character
	end

	-- Un joueur prêt, avec son profil et son personnage.
	function monde.joueur(id, data, x, y, z)
		local player = create("Player")
		player.UserId = id
		player.Name = "J" .. id
		player.DisplayName = player.Name
		player.CharacterAdded = signal()
		player.Kick = nothing
		player.Parent = Players
		table.insert(monde.players, player)
		monde.profils[player] = data
		Players.PlayerAdded:Fire(player)
		monde.personnage(player, x or 0, y or 0, z or 0)
		for _, callback in ready do
			callback(player, data)
		end
		return player
	end

	-- Départ, dans l'ordre de PlayerService : rappels, puis fermeture du profil ou retenue par le combat.
	function monde.quitte(player)
		table.remove(monde.players, table.find(monde.players, player))
		player.Parent = nil
		for _, callback in leaving do
			callback(player)
		end
		local function release()
			monde.profils[player] = nil
		end
		if not (monde.holder and monde.holder(player, release) == true) then
			release()
		end
		Players.PlayerRemoving:Fire(player)
		if player.Character then
			player.Character:Destroy()
			player.Character = nil
		end
	end

	function monde.arret()
		for _, callback in closers do
			callback()
		end
	end
	function monde.appelle(player, name, ...)
		return handlers[name](player, ...)
	end
	function monde.compte(kind)
		local n = 0
		for _, entry in monde.journal do
			n += if entry.kind == kind then 1 else 0
		end
		return n
	end
	-- Dernier message `name` reçu par ce joueur.
	function monde.dernier(player, name)
		for index = #monde.pushes, 1, -1 do
			local push = monde.pushes[index]
			if push.player == player and push.name == name then
				return push.payload
			end
		end
		return nil
	end
	return monde
end

-- Profil v11 valide au niveau donné, et le schéma pour le contrôler.
function Faux.profil(level, extra)
	local DataSchema = (require :: any)("../../src/shared/logic/DataSchema")
	local PlayerDefaults = (require :: any)("../../src/shared/data/PlayerDefaults")
	local schema = DataSchema.new(PlayerDefaults)
	local data = schema.default(1800000000)
	data.unspentPoints += (level - data.level) * PlayerDefaults.pointsPerLevel
	data.level = level
	for key, value in extra or {} do
		data[key] = value
	end
	return data, schema
end

return Faux
