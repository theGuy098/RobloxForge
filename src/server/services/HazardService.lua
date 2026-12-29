--!strict
-- Règle des régions côté serveur : une fois par seconde, lit la position de chaque joueur, avance sa jauge
-- (logic/Hazard) et n'envoie au client que les changements. Ne touche jamais à la vie du personnage.
-- Rien ne se passe tant que `start` n'est pas appelé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local HazardData = require(Shared.data.HazardData)
local Hazard = require(Shared.logic.Hazard)
local Region = require(Shared.logic.Region)
local Wind = require(Shared.logic.Wind)
local DayNight = require(Shared.logic.DayNight)
local GameClock = require(Shared.logic.GameClock)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Deps = {
	-- Ce qui entoure le joueur : drapeaux de Hazard.Context connus du monde (sentier, ponton, lave, feu...).
	zoneAt: ((position: Vector3) -> { [string]: any })?,
	-- Identifiants des objets portés ou tenus qui comptent contre la règle.
	itemsOf: ((player: Player) -> { string })?,
	-- Météo de la région (identifiant de WeatherData) ; nil = temps clair.
	weatherOf: ((regionId: string) -> string?)?,
	-- Applique le ralentissement. Par défaut : attribut "HazardMoveSpeed" sur le joueur.
	applySpeed: ((player: Player, factor: number, staminaRegen: number) -> ())?,
}

local HazardService = {}

local TICK = 1
local RATIO_STEP = 0.02

local deps: Deps = {}
local started = false
local states: { [Player]: any } = {}
local sent: { [Player]: string } = {}

local function defaultSpeed(player: Player, factor: number, staminaRegen: number)
	player:SetAttribute("HazardMoveSpeed", factor)
	player:SetAttribute("HazardStaminaRegen", staminaRegen)
end

-- Abri par défaut : une ville, ou une halte listée dans HazardData.shelterPlaces.
local function isShelter(x: number, z: number): boolean
	if Region.townAt(x, z) ~= nil then
		return true
	end
	for id, radius in HazardData.shelterPlaces do
		local place = Region.placeNear(x, z, radius)
		if place ~= nil and place.id == id then
			return true
		end
	end
	return false
end

local function update(player: Player, dt: number, now: number)
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return
	end
	local position = root.Position
	local regionId = Region.regionAt(position.X, position.Z)
	local velocity = root.AssemblyLinearVelocity
	local ctx: any = {
		now = now,
		isNight = DayNight.isNight(GameClock.hour(true, now, 0)),
		altitude = position.Y,
		moveX = velocity.X,
		moveZ = velocity.Z,
		shelter = isShelter(position.X, position.Z),
		weather = if deps.weatherOf ~= nil and regionId ~= nil
			then deps.weatherOf(regionId)
			else nil,
	}
	if deps.zoneAt ~= nil then
		for key, value in deps.zoneAt(position) do
			ctx[key] = value
		end
	end
	local items = if deps.itemsOf ~= nil then deps.itemsOf(player) else {}
	local result = Hazard.step(states[player], regionId, ctx, items, dt)
	states[player] = result.state
	local apply: (Player, number, number) -> () = deps.applySpeed or defaultSpeed
	apply(player, result.moveSpeed, result.staminaRegen)

	-- Empreinte : on n'envoie que ce que l'écran montrerait différemment.
	local flags = {}
	for name, on in result.flags do
		if on then
			table.insert(flags, name)
		end
	end
	table.sort(flags)
	local ratio = math.floor(result.ratio / RATIO_STEP + 0.5) * RATIO_STEP
	local key = `{result.kind}|{ratio}|{result.stage}|{table.concat(flags, ",")}`
	if key ~= sent[player] or result.message ~= nil then
		sent[player] = key
		local windAngle = if result.kind == "vent" then (Wind.at(now)) else nil
		RemoteService.push(player, "HazardState", {
			kind = result.kind,
			ratio = ratio,
			stage = result.stage,
			message = result.message,
			flags = result.flags,
			windAngle = windAngle,
		})
	end
end

function HazardService.ratio(player: Player): number
	local state = states[player]
	return if state ~= nil then state.gauge / HazardData.GAUGE_MAX else 0
end

function HazardService.start(injected: Deps?)
	if started then
		return
	end
	started = true
	deps = injected or {}
	Players.PlayerRemoving:Connect(function(player)
		states[player] = nil
		sent[player] = nil
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(TICK)
			local elapsed = os.clock() - last
			last = os.clock()
			local now = workspace:GetServerTimeNow()
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(update :: any, player, elapsed, now)
				if not ok then
					warn("[RobloxForge] HazardService : " .. tostring(err))
				end
			end
		end
	end)
end

return HazardService
