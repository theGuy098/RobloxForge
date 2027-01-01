--!strict
-- Pêche côté serveur : le joueur lance (le serveur trouve l'eau dans l'axe du regard), attend, ferre quand ça mord,
-- puis tire et lâche pendant que le serveur simule la tension. Le poisson est choisi au lancer d'après l'heure, la
-- météo et l'endroit de l'eau ; la prise ne paie qu'après un combat gagné, avec le plafond partagé de la récolte.
-- Éteint par défaut : drapeau ServerConfig.features.peche. Branchement : docs/reprise/branchement/recolte.md.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local GatherBuilder = require(Shared.logic.GatherBuilder)
local GatherRegions = require(Shared.data.GatherRegions)
local GatherRules = require(Shared.logic.GatherRules)
local MaterialData = require(Shared.data.MaterialData)
local Peche = require(Shared.logic.Peche)
local PecheData = require(Shared.data.PecheData)
local Progression = require(Shared.logic.Progression)
local Region = require(Shared.logic.Region)
local ProgressionData = require(Shared.data.ProgressionData)
local Weather = require(Shared.logic.Weather)
local DataService = require(script.Parent.Parent.persistence.DataService)
local GameEvents = require(script.Parent.GameEvents)
local GatherShared = require(script.Parent.GatherShared)
local LootService = require(script.Parent.LootService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local PecheService = {}

local REGION_ID = "val_d_aube"
local TICK = 0.1 -- secondes entre deux pas de simulation
local PUSH_EVERY = 0.25 -- secondes entre deux envois d'état pendant le combat
local FISH_LEVEL = 10 -- niveau de référence de la rivière pour l'écart de niveau de l'expérience

local home = PecheData.get(REGION_ID) :: PecheData.Region
local rules = PecheData.rules
local progression = Progression.new(ProgressionData.xp)
local random = Random.new()
local states: { [number]: Peche.State } = {}
local pushedAt: { [number]: number } = {}
local rods: { [number]: Model } = {}
local castFrom: { [number]: Vector3 } = {}
local waterLevel: { [number]: number } = {} -- niveau de l'eau du dernier lancer
local started = false

local function stateOf(player: Player): Peche.State
	local state = states[player.UserId]
	if state == nil then
		state = Peche.newState()
		states[player.UserId] = state
	end
	return state
end

local function dropRod(player: Player)
	local rod: Model? = rods[player.UserId]
	if rod ~= nil then
		rod:Destroy()
		rods[player.UserId] = nil
	end
end

local function holdRod(player: Player)
	dropRod(player)
	local character = player.Character
	local hand = character
		and (character:FindFirstChild("RightHand") or character:FindFirstChild("Right Arm"))
	if hand == nil or not hand:IsA("BasePart") then
		return
	end
	local rod = GatherBuilder.buildTool("canne")
	local handle = rod.PrimaryPart
	if handle == nil then
		rod:Destroy()
		return
	end
	rod:PivotTo(hand.CFrame * CFrame.new(0, -0.6, -2.2) * CFrame.Angles(math.rad(-60), 0, 0))
	local weld = Instance.new("WeldConstraint")
	weld.Part0 = hand
	weld.Part1 = handle
	weld.Parent = handle
	rod.Parent = character
	rods[player.UserId] = rod
end

local function push(player: Player, payload: { [string]: any })
	RemoteService.push(player, "PecheEtat", payload)
end

local function finishState(player: Player, phase: string)
	local state = stateOf(player)
	Peche.cancel(state)
	dropRod(player)
	push(player, { phase = phase })
end

local function cast(player: Player, easy: boolean): { [string]: any }
	local root = GatherShared.root(player)
	if root == nil or DataService.get(player) == nil then
		return { ok = false, reason = "mort" }
	end
	local look = root.CFrame.LookVector
	local x, z, kind, depth = Peche.findWater(
		GatherShared.reader(),
		rules,
		root.Position.X,
		root.Position.Z,
		look.X,
		look.Z
	)
	if x == nil or z == nil or kind == nil or depth == nil then
		return { ok = false, reason = "pas_d_eau" }
	end
	local now = os.clock()
	-- Hors du Val, `regions` n'est rempli que drapeau allumé : sinon, les poissons du Val.
	local here = Region.regionAt(x, z)
	local region = if here ~= nil then PecheData.get(here) or home else home
	local weather = Weather.at(region.weatherRegion, Workspace:GetServerTimeNow(), game.JobId)
	local habitat = Peche.habitat(kind, depth)
	local list = Peche.weights(region, GatherShared.hour(), weather.state, habitat)
	local ok, why = Peche.cast(rules, stateOf(player), {
		now = now,
		alive = GatherShared.alive(player),
		player = GatherShared.pos(root),
		landing = { x = x, z = z },
		fish = Peche.pick(list, random:NextNumber()),
		roll = random:NextNumber(),
		easy = easy,
		seed = `{player.UserId}:{math.floor(now)}`,
	})
	if not ok then
		return { ok = false, reason = why }
	end
	castFrom[player.UserId] = root.Position
	waterLevel[player.UserId] = (region :: any).level or FISH_LEVEL
	holdRod(player)
	push(player, { phase = "attente" })
	return { ok = true }
end

local function strike(player: Player): { [string]: any }
	local state = stateOf(player)
	local ok, why = Peche.strike(rules, state, os.clock())
	if not ok then
		if why == "trop_tot" then
			finishState(player, "trop_tot")
		end
		return { ok = false, reason = why }
	end
	push(player, { phase = "combat", tension = state.tension, fatigue = state.fatigue })
	return { ok = true }
end

-- Prise : matériau, unités, expérience (plafond partagé avec la récolte).
local function reward(player: Player, caught: Peche.Catch)
	local data = DataService.get(player)
	local fishId: string = caught.fish.id
	local ledger = GatherShared.ledger(player)
	local now = os.clock()
	local wanted = if caught.big then 2 else 1
	local units = GatherRules.capUnits(GatherRegions.rules, ledger, now, wanted)
	if data == nil or units <= 0 then
		push(player, { phase = "prise", material = fishId, units = 0, xp = 0 })
		return
	end
	LootService.apply(
		player,
		"recolte",
		{ ecus = 0, materials = { { id = fishId, count = units } }, equipment = {} }
	)
	pcall(
		GameEvents.emit,
		player,
		"resourceGathered",
		{ target = fishId, amount = units, kind = "peche" }
	)
	local xp = GatherRules.xp(
		progression,
		GatherRegions.rules,
		ledger,
		now,
		data.level,
		waterLevel[player.UserId] or FISH_LEVEL,
		rules.xpMinutesPerCatch
	)
	if xp > 0 then
		ProgressionService.grant(player, xp, 0)
	end
	local material = MaterialData.byId[fishId]
	push(player, {
		phase = "prise",
		material = fishId,
		name = if material ~= nil then material.name else fishId,
		units = units,
		xp = xp,
	})
end

-- Un pas de combat, et sa fin s'il y en a une : la prise paie, la casse et la fuite sont annoncées. Tout ce qui
-- simule le combat passe par ici, sinon la fin se perd et l'écran reste bloqué.
local function advance(player: Player, state: Peche.State, now: number): string
	local result = Peche.step(rules, state, now)
	if result == "prise" then
		local caught = Peche.landed(rules, state)
		dropRod(player)
		if caught ~= nil then
			reward(player, caught)
		end
	elseif result == "casse" or result == "echappe" then
		finishState(player, result)
	end
	return result
end

local function tick()
	local now = os.clock()
	for _, player in Players:GetPlayers() do
		local state = states[player.UserId]
		if state == nil or state.phase == "idle" then
			continue
		end
		local root = GatherShared.root(player)
		local from: Vector3? = castFrom[player.UserId]
		if
			not GatherShared.alive(player)
			or root == nil
			or (from ~= nil and (root.Position - from).Magnitude > rules.moveMax)
		then
			finishState(player, "echappe")
			continue
		end
		if state.phase == "wait" or state.phase == "bite" then
			local event = Peche.update(rules, state, now)
			if event == "touche" then
				push(player, { phase = "touche" })
			elseif event == "echappee" then
				finishState(player, "echappee")
			end
		elseif state.phase == "fight" then
			if advance(player, state, now) ~= "combat" then
				continue
			elseif now - (pushedAt[player.UserId] or 0) >= PUSH_EVERY then
				pushedAt[player.UserId] = now
				push(player, { phase = "combat", tension = state.tension, fatigue = state.fatigue })
			end
		end
	end
end

function PecheService.start()
	if started or not GatherShared.enabled("peche") then
		return
	end
	started = true
	RemoteService.on("PecheLancer", cast)
	RemoteService.on("PecheFerrer", strike)
	RemoteService.on("PecheTirer", function(player: Player, on: boolean)
		local state = stateOf(player)
		if state.phase == "fight" then
			-- Le temps écoulé est simulé avec l'ancien appui avant de prendre le nouveau.
			if advance(player, state, os.clock()) == "combat" then
				Peche.setReeling(state, on)
			end
		end
		return { ok = true }
	end)
	RemoteService.on("PecheAnnuler", function(player: Player)
		finishState(player, "echappe")
		return { ok = true }
	end)
	Players.PlayerRemoving:Connect(function(player: Player)
		dropRod(player)
		states[player.UserId] = nil
		pushedAt[player.UserId] = nil
		castFrom[player.UserId] = nil
		waterLevel[player.UserId] = nil
		GatherShared.forget(player)
	end)
	task.spawn(function()
		while started do
			local ok, err = (pcall :: any)(tick)
			if not ok then
				warn("[PecheService] " .. tostring(err))
			end
			task.wait(TICK)
		end
	end)
end

return PecheService
