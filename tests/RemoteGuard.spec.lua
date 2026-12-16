--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local RemoteGuard = Loader.load("logic", "RemoteGuard")
local RateLimiter = Loader.load("logic", "RateLimiter")
local Validators = Loader.load("logic", "Validators")
local RemoteDefinitions = Loader.load("data", "RemoteDefinitions")
local ProgressionData = Loader.load("data", "ProgressionData")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local config = { maxStrikes = 3, strikeWindowSeconds = 10, maxDrops = 5, dropWindowSeconds = 10 }

local function newGuard()
	local definitions = {
		{ name = "Info", kind = "function", args = {}, rate = { capacity = 2, refill = 0 } },
		{
			name = "Allocate",
			kind = "event",
			args = { Validators.oneOf({ "Force", "Agilite" }), Validators.integer(1, 10) },
			rate = { capacity = 100, refill = 100 },
		},
	}
	return RemoteGuard.new(definitions, RateLimiter.new, config)
end

return function()
	it("accepte une requête valide", function()
		local ok = newGuard():check("Allocate", 1, 0, { "Force", 3 }, 2)
		expect(ok).to.equal(true)
	end)

	it("rejette un remote inconnu", function()
		local ok, reason = newGuard():check("Inconnu", 1, 0, {}, 0)
		expect(ok).to.equal(false)
		expect(reason).to.equal("unknown_remote")
	end)

	it("rejette un mauvais nombre d'arguments", function()
		local guard = newGuard()
		local _, tooFew = guard:check("Allocate", 1, 0, { "Force" }, 1)
		local _, tooMany = guard:check("Allocate", 1, 0, { "Force", 3, "extra" }, 3)
		expect(tooFew).to.equal("bad_arity")
		expect(tooMany).to.equal("bad_arity")
	end)

	it("rejette un argument invalide avec sa position", function()
		local guard = newGuard()
		local _, badStat = guard:check("Allocate", 1, 0, { "Triche", 3 }, 2)
		local _, badAmount = guard:check("Allocate", 1, 0, { "Force", 999 }, 2)
		local _, notNumber = guard:check("Allocate", 1, 0, { "Force", "3" }, 2)
		expect(string.find(badStat, "bad_arg_1", 1, true)).to.be.ok()
		expect(string.find(badAmount, "bad_arg_2", 1, true)).to.be.ok()
		expect(string.find(notNumber, "bad_arg_2", 1, true)).to.be.ok()
	end)

	it("limite la cadence par joueur", function()
		local guard = newGuard()
		expect(guard:check("Info", 1, 0, {}, 0)).to.equal(true)
		expect(guard:check("Info", 1, 0, {}, 0)).to.equal(true)
		local ok, reason = guard:check("Info", 1, 0, {}, 0)
		expect(ok).to.equal(false)
		expect(reason).to.equal("rate_limited")
		expect(guard:check("Info", 2, 0, {}, 0)).to.equal(true)
	end)

	it("demande l'expulsion après trop de violations dans la fenêtre", function()
		local guard = newGuard()
		expect(guard:strike(1, 0)).to.equal(false)
		expect(guard:strike(1, 1)).to.equal(false)
		expect(guard:strike(1, 2)).to.equal(true)
	end)

	it("ne sanctionne pas quelques excès de cadence, seulement un déluge", function()
		local guard = newGuard()
		for i = 1, 4 do
			expect(guard:drop(1, i * 0.1)).to.equal(false)
		end
		expect(guard:drop(1, 0.6)).to.equal(true)
		expect(guard:drop(2, 0)).to.equal(false)
	end)

	it("oublie les excès de cadence anciens", function()
		local guard = newGuard()
		for i = 1, 4 do
			guard:drop(1, i)
		end
		expect(guard:drop(1, 100)).to.equal(false)
	end)

	it("oublie les violations trop anciennes", function()
		local guard = newGuard()
		guard:strike(1, 0)
		guard:strike(1, 1)
		expect(guard:strike(1, 100)).to.equal(false)
	end)

	it("refuse deux définitions du même nom", function()
		local d = { name = "A", kind = "event", args = {}, rate = { capacity = 1, refill = 1 } }
		expect(function()
			RemoteGuard.new({ d, d }, RateLimiter.new, config)
		end).to.throw("duplicate")
	end)

	it("valide toutes les définitions réelles du jeu", function()
		local definitions = RemoteDefinitions.build(
			Validators,
			ProgressionData.stats.names,
			PlayerDefaults.classIds
		)
		local guarded = {}
		for _, definition in definitions do
			if definition.kind ~= "serverEvent" then
				table.insert(guarded, definition)
			end
		end
		local guard = RemoteGuard.new(guarded, RateLimiter.new, config)
		expect(#definitions).to.be.greaterThan(0)
		expect(guard:check("AllocatePoint", 1, 0, { "Force", 3 }, 2)).to.equal(true)
		expect(guard:check("AllocatePoint", 1, 0, { "Chance", 3 }, 2)).to.equal(false)
		expect(guard:check("AllocatePoint", 1, 0, { "Force", -3 }, 2)).to.equal(false)
		expect(guard:check("CombatIntent", 1, 0, { "attack", 0, 0, 0, 0, "none" }, 6)).to.equal(
			true
		)
		expect(guard:check("CombatIntent", 1, 0, { "frapper", 0, 0, 0, 0, "none" }, 6)).to.equal(
			false
		)
		expect(guard:check("CombatIntent", 1, 0, { "attack", 0 / 0, 0, 0, 0, "none" }, 6)).to.equal(
			false
		)
		expect(guard:check("BuyClassBook", 1, 0, { "epeiste" }, 1)).to.equal(true)
		expect(guard:check("BuyClassBook", 1, 0, { "classe_inventee" }, 1)).to.equal(false)
		expect(guard:check("UseBook", 1, 0, { "123e4567-e89b-12d3-a456-426614174000" }, 1)).to.equal(
			true
		)
		expect(guard:check("UseBook", 1, 0, { "pas-un-guid" }, 1)).to.equal(false)
		expect(guard:check("GetServerInfo", 1, 0, {}, 0)).to.equal(true)
		expect(guard:check("DebugEcho", 1, 0, { "salut", 5 }, 2)).to.equal(true)
		expect(guard:check("DebugEcho", 1, 0, { string.rep("x", 500), 5 }, 2)).to.equal(false)
	end)

	it("tient une charge légère : 100 joueurs x 200 requêtes sans erreur", function()
		local definitions = RemoteDefinitions.build(
			Validators,
			ProgressionData.stats.names,
			PlayerDefaults.classIds
		)
		local guard = RemoteGuard.new(
			definitions,
			RateLimiter.new,
			{ maxStrikes = 1000, strikeWindowSeconds = 60, maxDrops = 1000, dropWindowSeconds = 60 }
		)
		local accepted, rejected = 0, 0
		for tick = 1, 200 do
			for userId = 1, 100 do
				local ok = guard:check("GetServerInfo", userId, tick * 2, {}, 0)
				if ok then
					accepted += 1
				else
					rejected += 1
				end
			end
		end
		expect(accepted + rejected).to.equal(20000)
		expect(accepted).to.be.greaterThan(0)
	end)
end
