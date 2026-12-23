--!nocheck
-- Simulation à graine fixe : des centaines d'heures de jeu avec paisibles, bandits, chasseurs et tricheurs.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Pvp = Loader.load("logic", "Pvp")
local Crime = Loader.load("logic", "Crime")
local Prison = Loader.load("logic", "Prison")
local Bounty = Loader.load("logic", "Bounty")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local PrisonData = Loader.load("data", "PrisonData")
local CrimeData = Loader.load("data", "CrimeData")
local schema = DataSchema.new(PlayerDefaults)

local STEP = 60
local HOURS = 300

local function seeded(seed)
	local state = seed
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

local function simulate(seed)
	local rng = seeded(seed)
	local players = {}
	for id = 1, 16 do
		local data = schema.default(1000)
		data.ecus = 20000
		players[id] = {
			userId = id,
			level = 40 + (id % 5) * 10,
			data = data,
			-- 1 à 6 : paisibles ; 7 à 11 : bandits ; 12 à 16 : chasseurs.
			kind = if id <= 6 then "paisible" elseif id <= 11 then "bandit" else "chasseur",
		}
	end

	local function money()
		local total = 0
		for _, p in players do
			total += p.data.ecus + Crime.read(p.data).deposit
		end
		return total
	end

	local function fighter(p, onRoad)
		return {
			userId = p.userId,
			level = p.level,
			x = -29840,
			z = -5520,
			onRoad = onRoad,
			hostile = p.kind ~= "paisible",
			crime = Crime.read(p.data).state,
		}
	end

	local ledger, escape = {}, Prison.newEscape()
	local stats =
		{ kills = 0, captures = 0, paid = 0, refused = 0, escapes = 0, fines = 0, maxSentence = 0 }
	local before = money()
	local problems = {}
	local function check(ok, message)
		if not ok then
			table.insert(problems, message)
		end
	end

	for minute = 1, HOURS * 60 do
		local now = minute * STEP
		local day = math.floor(minute / (8 * 60))
		Pvp.prune(ledger, now)
		local a = players[1 + math.floor(rng() * #players)]
		local v = players[1 + math.floor(rng() * #players)]
		local onRoad = rng() < 0.6
		local roll = rng()

		if a.kind == "chasseur" then
			local wanted = {}
			for _, p in players do
				table.insert(wanted, { userId = p.userId, level = p.level, data = p.data })
			end
			local board = Bounty.board(wanted)
			if board[1] ~= nil then
				local t = players[board[1].userId]
				if Bounty.take(a.data, a, t.data, t, now, day) then
					local ok = Pvp.canHit(
						fighter(a, onRoad),
						fighter(t, onRoad),
						{ now = now, aggression = ledger }
					)
					if ok and rng() < 0.3 then
						local claim = Bounty.claim(a.data, a, t.data, t, now + 1, day)
						if claim then
							stats.captures += 1
							stats.paid += claim.paid
							if claim.refusal then
								stats.refused += 1
							end
							check(
								Bounty.claim(a.data, a, t.data, t, now + 2, day) == nil,
								"paie double"
							)
						end
					end
				end
			end
		else
			-- Les paisibles « cliquent » aussi sur les autres : sans mode attaque, rien ne part.
			local ok, _, info = Pvp.canHit(
				fighter(a, onRoad),
				fighter(v, onRoad),
				{ now = now, aggression = ledger }
			)
			if ok then
				Pvp.record(ledger, a.userId, v.userId, now)
				if info.crime then
					Crime.aggression(a.data, a.level)
				end
				-- La victime riposte parfois.
				local back, _, reply = Pvp.canHit(
					fighter(v, onRoad),
					fighter(a, onRoad),
					{ now = now + 1, aggression = ledger }
				)
				if back and reply.selfDefense then
					check(not reply.crime, "riposte comptée comme un crime")
				end
				if info.crime and roll < 0.5 then
					stats.kills += 1
					Crime.murder(a.data, {
						victimId = v.userId,
						level = a.level,
						day = day,
						witnesses = math.floor(rng() * 8),
					})
					if rng() < 0.3 and Crime.read(a.data).state == "criminel" then
						Crime.deposit(a.data, v.data, v.userId, 100)
					end
				end
			end
		end

		if a.kind == "bandit" and roll > 0.97 then
			if rng() < 0.4 then
				if Crime.payFine(a.data) then
					stats.fines += 1
				end
			elseif rng() < 0.5 then
				Crime.repair(a.data, v.data, v.userId, 100)
			else
				Prison.jail(a.data, "reddition")
			end
		end

		if escape.done then
			escape = Prison.newEscape()
		end
		for _, p in players do
			local record = Crime.read(p.data)
			if record.state == "prison" then
				stats.maxSentence = math.max(stats.maxSentence, record.sentence)
				if rng() < 0.3 then
					local work = Prison.startWork(p.data, "coudre_bandages", now)
					Prison.finishWork(p.data, work, now + 30)
				end
				if rng() < 0.2 then
					local stage = PrisonData.escape.stages[escape.stage]
					local result = if stage
						then Prison.escapeStep(escape, p.userId, p.data, stage, minute // 5, rng)
						else nil
					if result == "escaped" or result == "caught" then
						for _, id in escape.last do
							if result == "escaped" then
								if Prison.escaped(players[id].data, players[id].level) then
									stats.escapes += 1
								end
							else
								Prison.caught(players[id].data)
							end
						end
					end
				end
				Prison.tick(p.data, STEP)
			else
				Crime.tick(p.data, STEP)
			end
			record = Crime.read(p.data)
			check(p.data.ecus >= 0 and p.data.ecus % 1 == 0, "bourse négative ou non entière")
			check(record.sentence <= PrisonData.sentenceMax, "peine hors borne")
			check(record.deposit <= record.bounty, "dépôt plus grand que la prime")
			check(
				record.bounty
					<= Crime.hourly(200)
						* (CrimeData.bountyMaxHours + CrimeData.depositMaxHours),
				"prime hors borne"
			)
			if p.kind == "paisible" then
				check(record.state == "innocent", "paisible fiché : " .. record.state)
			end
		end

		local total = money()
		check(total <= before, "argent créé")
		before = total
		if #problems > 0 then
			break
		end
	end

	for _, p in players do
		check(schema.validate(p.data) == true, "profil invalide")
	end
	return stats, problems, before
end

return function()
	describe("Simulation du crime", function()
		for _, seed in { 7, 1234 } do
			it("tient sur " .. HOURS .. " heures, graine " .. seed, function()
				local stats, problems = simulate(seed)
				expect(problems[1]).to.equal(nil)
				-- La simulation a bien tout traversé.
				for _, name in
					{ "kills", "captures", "paid", "refused", "escapes", "fines", "maxSentence" }
				do
					expect(stats[name] > 0).to.equal(true)
				end
			end)
		end
		it("est reproductible", function()
			local first, _, firstMoney = simulate(99)
			local second, _, secondMoney = simulate(99)
			expect(firstMoney).to.equal(secondMoney)
			expect(first.paid).to.equal(second.paid)
		end)
	end)
end
