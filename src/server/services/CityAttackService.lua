--!strict
-- Ville attaquée côté serveur : joue la bataille de ce serveur, rapporte son issue à l'état du monde, puis
-- fige le résultat commun. Rien tant que `start` n'est pas appelé.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CityAttackData = require(Shared.data.CityAttackData)
local CityAttack = require(Shared.logic.CityAttack)
local DataService = require(script.Parent.Parent.persistence.DataService)
local RegionMap = require(Shared.data.RegionMap)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

export type Deps = {
	world: any,
	-- Faux si le geste n'est pas permis (outil, ingrédient...). Par défaut : tout est permis.
	canAct: ((player: Player, role: string) -> boolean)?,
	-- Les monstres de l'assaut (AssautMonstres par défaut).
	monsters: any?,
}

local CityAttackService = {}

local deps: Deps? = nil
local monsters: any = nil
local battle: CityAttack.Battle? = nil
local battleId = ""
local participated = false
local reported = ""
local lastSettleTry = -math.huge
local lastNews = ""
local told: { [Player]: string } = {}

-- Entre deux essais de règlement (chacun relit les comptes).
local SETTLE_RETRY = 60

local function inTown(player: Player, townId: string): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root == nil then
		return false
	end
	for _, town in RegionMap.towns do
		if town.id == townId then
			local reach = town.radius + CityAttackData.REACH_EXTRA
			local dx, dz = root.Position.X - town.x, root.Position.Z - town.z
			return dx * dx + dz * dz <= reach * reach
		end
	end
	return false
end

local function act(player: Player, role: string): boolean
	local injected = deps
	local current = battle
	local attack = CityAttack.current(os.time())
	if
		injected == nil
		or current == nil
		or attack.id ~= battleId
		or not inTown(player, attack.town)
	then
		return false
	end
	if injected.canAct ~= nil and not injected.canAct(player, role) then
		return false
	end
	local ok = CityAttack.act(current, tostring(player.UserId), role)
	participated = participated or ok
	return ok
end

-- À appeler par le combat quand un joueur frappe un monstre de l'assaut.
function CityAttackService.recordHit(player: Player): boolean
	return act(player, "combat")
end

-- Pour la forge, le coffre et le marché : ce service est-il fermé dans cette ville ?
function CityAttackService.isClosed(townId: string, service: string): boolean
	local injected = deps
	if injected == nil then
		return false
	end
	local now = os.time()
	local week = math.floor(now / CityAttackData.WEEK)
	for offset = -1, 0 do
		local verdict = injected.world.once("verdicts", `atk{week + offset}`)
		if CityAttack.isClosed(verdict, townId, service, now) then
			return true
		end
	end
	return false
end

local function step(dt: number)
	local injected = deps :: Deps
	local world = injected.world
	local now = os.time()
	local attack = CityAttack.current(now)
	local phase = CityAttack.phase(attack, now)
	world.setActive("evenements", phase == "assaut" or phase == "reglement")

	local levels: { number } = {}
	if phase == "assaut" then
		local present = 0
		for _, player in Players:GetPlayers() do
			if inTown(player, attack.town) then
				present += 1
				local data: any = DataService.get(player)
				if data ~= nil then
					table.insert(levels, data.level)
				end
			end
		end
		if battleId ~= attack.id then
			battle, battleId, participated = CityAttack.newBattle(), attack.id, false
			-- Un serveur arrivé en cours d'assaut rattrape l'horloge sans vagues passées.
			local current = battle :: CityAttack.Battle
			current.elapsed = now - attack.start
			while
				current.wave < #CityAttackData.WAVE_STARTS
				and CityAttackData.WAVE_STARTS[current.wave + 1] < current.elapsed - 30
			do
				current.wave += 1
			end
		end
		CityAttack.tick(battle :: CityAttack.Battle, math.min(dt, 5), present)
	end

	-- Vagues à la porte : posées pendant l'assaut, retirées dès qu'il est fini ou perdu.
	monsters.sync(
		attack,
		if phase == "assaut" and battleId == attack.id then battle else nil,
		levels
	)

	local current = battle
	-- Le serveur rapporte dès que sa bataille est jouée, s'il y a eu au moins un défenseur.
	if current ~= nil and battleId == attack.id and reported ~= attack.id then
		if current.lost or phase == "reglement" then
			reported = attack.id
			if participated then
				world.add("evenements", `{attack.id}:total`, 1)
				if not current.lost then
					world.add("evenements", `{attack.id}:held`, 1)
				end
				world.flush("evenements")
			end
		end
	end

	if
		CityAttack.canSettle(attack, now)
		and now - lastSettleTry >= SETTLE_RETRY
		and world.once("verdicts", attack.id) == nil
	then
		lastSettleTry = now
		-- On ne tranche que sur des comptes réellement relus.
		if
			world.refresh("evenements")
			and world.refresh("verdicts")
			and world.once("verdicts", attack.id) == nil
		then
			local verdict = CityAttack.verdict(
				attack,
				world.total("evenements", `{attack.id}:held`),
				world.total("evenements", `{attack.id}:total`)
			)
			world.setOnce("verdicts", attack.id, verdict)
			world.flush("verdicts")
		end
	end

	local own = if battleId == attack.id then current else nil
	local door = if phase == "signes" or phase == "assaut" then monsters.gate(attack) else nil
	local news = {
		town = attack.town,
		phase = phase,
		signs = CityAttack.signs(attack, now),
		start = attack.start,
		gate = if own ~= nil then math.floor(own.gate) else nil,
		wave = if own ~= nil then own.wave else nil,
		lost = if own ~= nil then own.lost else nil,
		alive = if phase == "assaut" then monsters.alive() else nil,
		door = if door ~= nil then { id = door.id, x = door.x, z = door.z } else nil,
	}
	-- Envoyé seulement quand quelque chose change, et une fois à chaque nouveau joueur.
	lastNews =
		`{attack.id}|{phase}|{#news.signs}|{news.gate}|{news.wave}|{news.alive}|{news.lost}|{door ~= nil}`
	for _, player in Players:GetPlayers() do
		if told[player] ~= lastNews then
			told[player] = lastNews
			RemoteService.push(player, "WorldNews", { attack = news })
		end
	end
end

function CityAttackService.start(injected: Deps?)
	if deps ~= nil or injected == nil then
		return
	end
	deps = injected
	monsters = injected.monsters or require(script.Parent.AssautMonstres)
	if monsters.start then
		monsters.start({
			onHit = function(player: Player)
				CityAttackService.recordHit(player)
			end,
			onKill = function(_player: Player, points: number)
				local current = battle
				if current ~= nil and deps ~= nil then
					participated = true
					CityAttack.slay(current, points)
				end
			end,
		})
	end
	Players.PlayerRemoving:Connect(function(player)
		told[player] = nil
	end)
	RemoteService.on("CityRole", function(player: Player, role: string)
		return { ok = act(player, role) }
	end)
	task.spawn(function()
		local last = os.clock()
		while true do
			task.wait(1)
			local elapsed = os.clock() - last
			last = os.clock()
			local ok, err = pcall(step :: any, elapsed)
			if not ok then
				warn("[RobloxForge] CityAttackService : " .. tostring(err))
			end
		end
	end)
end

return CityAttackService
