--!strict
-- Projets de guilde (drapeau `projetsGuilde`, avec `guildeJoueurs`) : reçoit les faits du jeu (GameEvents), les
-- regroupe, et les écrit dans le document de guilde. Le tableau de l'étage lit l'état. NON VÉRIFIÉ EN STUDIO.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local GuildeData = require(Shared.data.GuildeJoueursData)
local ProjetsData = require(Shared.data.ProjetsGuildeData)
local Logic = require(Shared.logic.ProjetsGuilde)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)
local NomMagasin = require(script.Parent.Parent.persistence.NomMagasin)

export type Store = {
	get: (key: string) -> (boolean, any),
	update: (key: string, transform: (any) -> any) -> (boolean, any),
}
export type Deps = {
	store: Store?,
	now: (() -> number)?,
	guildOf: ((userId: number) -> string?)?,
}

type Pending = { guild: string, week: number, amount: number, won: boolean }

local ProjetsGuildeService = {}

local started = false
local store: Store
local clock: () -> number
local guildOf: (userId: number) -> string?
-- Avancées pas encore écrites, par joueur.
local pending: { [number]: Pending } = {}
-- Dernier état écrit de chaque guilde : pour écrire tout de suite quand le but est atteint.
local progress: { [string]: { w: number, n: number } } = {}

-- Écrit tout ce qui attend pour cette guilde. En cas d'échec, les avancées restent en attente.
function ProjetsGuildeService.flush(guild: string)
	local week = Logic.week(clock())
	local taken: { [number]: Pending } = {}
	local gain: Logic.Gain = { week = week, adds = {}, winners = {} }
	for userId, entry in pending do
		if entry.guild == guild then
			pending[userId] = nil
			if entry.week == week then
				taken[userId] = entry
				gain.adds[userId] = entry.amount
				if entry.won then
					gain.winners[userId] = true
				end
			end
		end
	end
	if next(taken) == nil then
		return
	end
	local written: any = nil
	local ok = store.update("g/" .. guild, function(raw: any): any
		written = Logic.apply(raw, gain, clock())
		return written
	end)
	if ok then
		if written ~= nil then
			progress[guild] = { w = week, n = written.projet.n }
		end
		return
	end
	for userId, entry in taken do
		local newer = pending[userId]
		if newer == nil then
			pending[userId] = entry
		elseif newer.guild == guild and newer.week == week then
			newer.amount += entry.amount
			newer.won = newer.won or entry.won
		end
	end
end

function ProjetsGuildeService.flushAll()
	local guilds: { [string]: boolean } = {}
	for _, entry in pending do
		guilds[entry.guild] = true
	end
	for guild in guilds do
		ProjetsGuildeService.flush(guild)
	end
end

-- Appelé par GameEvents avec un fait de quête. Seuls le fait de la semaine et le donjon de la semaine comptent.
function ProjetsGuildeService.receive(player: Player, name: string, payload: any)
	if not started then
		return
	end
	local week = Logic.week(clock())
	local goal = Logic.goal(week)
	local counts = name == goal.fact
	local won = name == "dungeon"
		and type(payload) == "table"
		and payload.target == Logic.boss(week).dungeon
	local guild = if counts or won then guildOf(player.UserId) else nil
	if guild == nil then
		return
	end
	local userId = player.UserId
	local entry = pending[userId]
	if entry == nil or entry.guild ~= guild or entry.week ~= week then
		entry = { guild = guild, week = week, amount = 0, won = false }
		pending[userId] = entry
	end
	local current = entry :: Pending
	if counts then
		local amount = if type(payload) == "table" then payload.amount else nil
		current.amount += if type(amount) == "number" then amount else 1
	end
	current.won = current.won or won
	local known = progress[guild]
	local before = if known ~= nil and known.w == week then known.n else 0
	local waiting = 0
	for _, other in pending do
		if other.guild == guild and other.week == week then
			waiting += other.amount
		end
	end
	if won or (counts and before < goal.target and before + waiting >= goal.target) then
		-- À part : GameEvents.emit ne doit jamais attendre le magasin.
		task.spawn(ProjetsGuildeService.flush, guild :: string)
	end
end

local function view(player: Player): any
	local guild = guildOf(player.UserId)
	if guild == nil then
		return { ok = false, reason = "sans_guilde" }
	end
	-- Écrit d'abord ce qui attend : le tableau montre la vraie avancée, et une somme due est versée.
	ProjetsGuildeService.flush(guild)
	local ok, doc = store.get("g/" .. guild)
	if not ok then
		return { ok = false, reason = "indisponible" }
	end
	if type(doc) ~= "table" or doc.dead or doc.members[tostring(player.UserId)] == nil then
		return { ok = false, reason = "sans_guilde" }
	end
	local now = clock()
	local week = Logic.week(now)
	local project, door = Logic.read(doc, week)
	-- Récompense restée due (coffre plein) : nouvel essai.
	local goal = Logic.goal(week)
	if (project.n >= goal.target and not project.paid) or (door.won and not door.paid) then
		local gain = { week = week, adds = { [player.UserId] = 0 }, winners = {} }
		local written: any = nil
		local paidOk = store.update("g/" .. guild, function(raw: any): any
			written = Logic.apply(raw, gain, clock())
			return written
		end)
		if paidOk and written ~= nil then
			project, door = Logic.read(written, week)
		end
	end
	progress[guild] = { w = week, n = project.n }
	local boss = Logic.boss(week)
	return {
		ok = true,
		vue = {
			goal = goal.id,
			n = project.n,
			target = goal.target,
			reward = goal.reward,
			paid = project.paid,
			boss = boss.name,
			level = boss.levelMin,
			bossReward = ProjetsData.bossReward,
			won = door.won,
			bossPaid = door.paid,
			left = Logic.secondsLeft(now),
		},
	}
end

local function dataStore(): Store
	local remote = game:GetService("DataStoreService")
		:GetDataStore(NomMagasin(GuildeData.storeName))
	return {
		get = function(key: string): (boolean, any)
			return pcall(function(): any
				return (remote:GetAsync(key))
			end)
		end,
		update = function(key: string, transform: (any) -> any): (boolean, any)
			return pcall(function(): any
				return (remote:UpdateAsync(key, transform))
			end)
		end,
	}
end

function ProjetsGuildeService.start(injected: Deps?)
	local features = ServerConfig.features :: any
	if started or features.projetsGuilde ~= true or features.guildeJoueurs ~= true then
		return
	end
	started = true
	local deps: Deps = injected or {}
	store = deps.store or dataStore()
	clock = deps.now or function(): number
		return os.time()
	end
	guildOf = deps.guildOf
		or function(userId: number): string?
			return (require(script.Parent.GuildeJoueursService) :: any).guildIdOf(userId)
		end
	RemoteService.on("ProjetsGuildeEtat", view)
	Players.PlayerRemoving:Connect(function(player: Player)
		local entry = pending[player.UserId]
		if entry ~= nil then
			ProjetsGuildeService.flush(entry.guild)
		end
	end)
	game:BindToClose(ProjetsGuildeService.flushAll)
	task.spawn(function()
		while started do
			task.wait(ProjetsData.flushSeconds)
			ProjetsGuildeService.flushAll()
		end
	end)
end

return ProjetsGuildeService
