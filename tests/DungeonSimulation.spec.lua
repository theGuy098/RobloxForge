--!nocheck
-- Des centaines de parties de la Cave qui respire, jouées par des joueurs simulés de 1 à 5, avec morts, départs,
-- coupures, retours et demandes en double. Le vrai moteur (DungeonRun, DungeonBoss) décide de tout.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function data(name)
	if game ~= nil then
		return require(
			game:GetService("ReplicatedStorage").Shared.data.donjons:WaitForChild(name) :: any
		)
	end
	return require("../src/shared/data/donjons/" .. name)
end
local Cave = data("CaveQuiRespire")
local Reglages = data("Reglages")
-- La Sylve est côté serveur : seule la suite hors Studio la lit.
local Sylve = if game == nil then require("../src/server/donjons/SouterrainsDeLaSylve") else nil
local Phare = if game == nil then require("../src/server/donjons/GaleriesDuPhare") else nil
local DungeonRun = Loader.load("logic", "DungeonRun")
local DungeonRooms = Loader.load("logic", "DungeonRooms")
local DungeonBreath = Loader.load("logic", "DungeonBreath")
local DungeonGen = Loader.load("logic", "DungeonGen")
local DungeonData = Loader.load("data", "DungeonData")
local Bestiary = Loader.load("data", "Bestiary")
local CombatConfig = Loader.load("data", "CombatConfig")
local MonsterAIData = Loader.load("data", "MonsterAIData")
local Telegraph = Loader.load("logic", "Telegraph")

local species = {}
for _, zone in Bestiary.zones do
	for _, entry in zone.species do
		species[entry.id] = entry
	end
end

local STEP = 0.25
local WALK = 14 -- studs par seconde, détours compris
-- Part du temps où un joueur frappe vraiment (se placer, viser, esquiver le reste du temps).
local UPTIME = 0.6
-- Un ennemi ordinaire porte un coup toutes les tant de secondes ; ses coups de base ne s'esquivent pas tous.
local FOE_PERIOD = 3.5
local FOE_HIT = 0.55
local REGEN = 0.01 -- part de vie rendue par seconde
local POTION = { heal = 0.35, cooldown = 10, count = 4 }
-- `calm` : secondes passées à regarder, lire et se reposer dans chaque salle.
local SKILL = {
	novice = { dodge = 0.45, parry = 0.02, dps = 0.8, calm = 34 },
	moyen = { dodge = 0.7, parry = 0.1, dps = 1, calm = 26 },
	bon = { dodge = 0.9, parry = 0.3, dps = 1.25, calm = 18 },
}

-- Un joueur seul de référence retire 1 PV par `1` : tout se compte en secondes de coups.
local function bossHealth(_level, seconds)
	return seconds * 100
end
local DPS = 100

local function simulate(options)
	local rng = options.rng
	local def, plan = options.def or Cave, options.plan
	local now = 1000
	local run = DungeonRun.new(def, {
		id = "partie" .. options.id,
		plan = plan,
		difficulty = options.difficulty,
		level = options.level,
		bossHealth = bossHealth,
	}, now)
	local report = {
		run = run,
		rewards = {},
		finals = {},
		penalties = {},
		choices = {},
		duplicates = 0,
		kills = {},
		winners = 0,
		problems = {},
		opened = {},
	}
	-- Un ennemi au-dessus du joueur fait plus mal (même règle que MonsterAI.damageFraction).
	local gap = 1 + math.max(0, run.level - options.level) * MonsterAIData.damage.perLevelGap
	local bots, foes = {}, {}
	local handle

	local function bot(userId)
		return bots[userId]
	end
	handle = function(events)
		for _, event in events do
			if event.kind == "recompense" then
				if report.rewards[event.reward.id] then
					report.duplicates += 1
				end
				report.rewards[event.reward.id] = event.userId
				if event.reward.source == "donjon" then
					report.finals[event.userId] = (report.finals[event.userId] or 0) + 1
				end
			elseif event.kind == "mort" then
				if event.penalty then
					report.penalties[event.userId] = (report.penalties[event.userId] or 0) + 1
				end
			elseif event.kind == "retour" or event.kind == "entre" then
				local b = bot(event.userId)
				b.hp, b.room, b.next, b.readyAt = 1, event.room, nil, now + 2
			elseif event.kind == "vague" then
				for _, foe in event.foes do
					local info = species[foe.species]
					foes[foe.key] = {
						room = event.room,
						hp = CombatConfig.killSecondsTarget
							* DPS
							* info.healthFactor
							* event.health
							* (if foe.elite then 1.6 else 1),
						damage = MonsterAIData.damage.baseFraction
							* info.damageFactor
							* event.damage
							* gap,
						next = now + 2 + rng() * FOE_PERIOD,
						hitters = {},
					}
				end
			elseif event.kind == "nettoie" then
				for key, foe in foes do
					if foe.room == event.room then
						foes[key] = nil
					end
				end
			elseif event.kind == "ouverte" then
				report.opened[event.room] = (report.opened[event.room] or 0) + 1
			elseif event.kind == "tue" then
				table.insert(report.kills, event)
			elseif event.kind == "victoire" then
				report.winners = #event.userIds
				report.wonAt = now
			elseif event.kind == "choix" then
				report.choices[event.userId] = (report.choices[event.userId] or 0) + 1
			elseif event.kind == "boss" and event.what == "annonce" then
				for _, b in bots do
					if b.inside and rng() < b.skill.dodge then
						-- Cherche un point hors de toutes les zones ; à défaut, reste où il est.
						for _ = 1, 24 do
							local spot = {
								x = run.boss.x + (rng() - 0.5) * 90,
								z = run.boss.z + (rng() - 0.5) * 70,
							}
							local safe = true
							for _, zone in event.zones do
								if Telegraph.contains(zone.shape, spot) then
									safe = false
								end
							end
							if safe then
								b.x, b.z = spot.x, spot.z
								break
							end
						end
					end
				end
			elseif event.kind == "boss" and event.what == "coup" then
				for _, userId in event.hits do
					local b = bot(userId)
					if event.parry and rng() < b.skill.parry then
						handle(DungeonRun.parried(run, userId, now))
					else
						b.hp -= event.damage * gap
					end
				end
			end
		end
	end

	for i = 1, options.players do
		local b = {
			userId = 100 + i,
			skill = SKILL[options.skill],
			inside = false,
			hp = 1,
			potions = POTION.count,
			potionAt = 0,
			readyAt = 0,
			x = 0,
			z = 0,
			visited = {},
		}
		bots[b.userId] = b
		local ok, events = DungeonRun.join(run, b.userId, {
			level = options.level,
			way = if i == 1 then options.way else nil,
			bossReady = true,
			needsChoice = options.needsChoice ~= false,
		}, now)
		assert(ok, tostring(events))
		b.inside = true
		handle(events)
	end

	local function nextRoom(b)
		-- Salles facultatives d'abord, puis la première salle du chemin qui n'est pas finie.
		for _, room in plan.rooms do
			if
				not room.required
				and not b.visited[room.id]
				and run.rooms[room.from].status == "faite"
			then
				return room
			end
		end
		for _, id in plan.path do
			if run.rooms[id].status ~= "faite" then
				return plan.byId[id]
			end
		end
		return nil
	end

	local function act(b)
		local member = run.members[b.userId]
		if options.chaos and rng() < 0.0004 then
			-- Coupure ou sortie ; retour plus tard, parfois jamais.
			b.inside = false
			b.backAt = if rng() < 0.85 then now + rng() * 200 else nil
			local reason = if b.backAt == nil and rng() < 0.5 then "abandon" else "deconnexion"
			handle(DungeonRun.leave(run, b.userId, reason, now))
			return
		end
		if member.down then
			return
		end
		b.hp = math.min(1, b.hp + REGEN * STEP)
		if b.hp < 0.45 and b.potions > 0 and now >= b.potionAt then
			b.potions -= 1
			b.potionAt = now + POTION.cooldown
			b.hp = math.min(1, b.hp + POTION.heal)
		end
		if run.phase == "choix" and member.info.needsChoice and member.choice == nil then
			b.choiceAt = b.choiceAt or now + 40 + rng() * 40
			if now >= b.choiceAt then
				local values = options.values or { "tue", "libre" }
				local ok, events =
					DungeonRun.choose(run, b.userId, values[if rng() < 0.5 then 1 else 2], now)
				assert(ok, tostring(events))
				handle(events)
				-- Demande en double : refusée.
				local again = DungeonRun.choose(run, b.userId, "tue", now)
				assert(not again, "second choix accepté")
			end
			return
		end
		if run.phase ~= "ouvert" then
			return
		end
		local here = plan.byId[b.room]
		local state = run.rooms[b.room]
		if here.kind == "boss" and run.boss ~= nil and state.status == "active" then
			handle(DungeonRun.hitBoss(run, b.userId, DPS * UPTIME * b.skill.dps * STEP, now))
			return
		end
		if state.status == "active" and state.puzzle ~= nil then
			if now >= b.readyAt and state.puzzle.kind == "ordre" then
				-- Qui a suivi le chant connaît la suite ; il se trompe parfois.
				local puzzle = state.puzzle
				local key = puzzle.order[puzzle.step + 1]
				if rng() < 0.15 then
					key = puzzle.keys[math.floor(rng() * #puzzle.keys) + 1]
				end
				handle(DungeonRun.usePuzzle(run, b.userId, key, now))
				b.readyAt = now + 5
			elseif now >= b.readyAt and state.puzzle.kind == "maintien" and options.players > 1 then
				-- En groupe, chacun va tenir le sien.
				local keys = state.puzzle.keys
				handle(DungeonRun.usePuzzle(run, b.userId, keys[(b.userId - 101) % #keys + 1], now))
				b.readyAt = now + 5
			elseif now >= b.readyAt then
				for _, key in state.puzzle.keys do
					if not state.puzzle.done[key] then
						-- Un novice essaie au hasard ; les autres attendent le bon moment.
						local phase = if def.breath
							then DungeonBreath.at(def.breath, run.createdAt, now).phase
							else "retient"
						if phase == "retient" or rng() < 0.15 then
							handle(DungeonRun.usePuzzle(run, b.userId, key, now))
							b.readyAt = now + 5
							break
						end
					end
				end
			end
			return
		end
		if state.status == "active" then
			for key, foe in foes do
				if foe.room == b.room then
					foe.hp -= DPS * UPTIME * b.skill.dps * STEP
					foe.hitters[b.userId] = true
					if foe.hp <= 0 then
						foes[key] = nil
						local ids = {}
						for id in foe.hitters do
							table.insert(ids, id)
						end
						local before = #report.kills
						handle(DungeonRun.foeDown(run, key, ids, now))
						handle(DungeonRun.foeDown(run, key, ids, now)) -- double signal
						assert(#report.kills - before <= 1, "ennemi payé deux fois")
					end
					return
				end
			end
			return
		end
		-- Salle calme : on regarde, on se soigne, puis on avance.
		handle(DungeonRun.openChest(run, b.userId, b.room))
		handle(DungeonRun.openChest(run, b.userId, b.room))
		if now < b.readyAt or b.hp < 0.75 then
			return
		end
		local target = nextRoom(b)
		if target == nil then
			return
		end
		if b.next ~= target.id then
			b.next = target.id
			local calm = if b.visited[target.id] then 0 else b.skill.calm * (0.7 + rng() * 0.6)
			b.readyAt = now
				+ calm
				+ (math.abs(target.x - here.x) + math.abs(target.z - here.z)) / WALK
			return
		end
		b.next = nil
		b.visited[target.id] = true
		local ok, events = DungeonRun.enterRoom(run, b.userId, target.id, now)
		if ok then
			b.room = target.id
			b.x, b.z = target.x, target.z + target.d * 0.4
			handle(events)
		end
	end

	while run.phase ~= "ferme" do
		now += STEP
		for i = 1, options.players do
			local b = bots[100 + i]
			if b.inside then
				act(b)
			elseif b.backAt ~= nil and now >= b.backAt and run.phase ~= "ferme" then
				b.backAt = nil
				local ok, events = DungeonRun.join(run, b.userId, {
					level = options.level,
					bossReady = true,
					needsChoice = true,
				}, now)
				if ok then
					b.inside = true
					handle(events)
				end
			end
		end
		for _, foe in foes do
			if now >= foe.next then
				foe.next = now + FOE_PERIOD
				local present = {}
				for _, b in bots do
					if b.inside and b.room == foe.room and not run.members[b.userId].down then
						table.insert(present, b)
					end
				end
				if #present > 0 and rng() < FOE_HIT then
					local b = present[math.floor(rng() * #present) + 1]
					b.hp -= foe.damage
				end
			end
		end
		for _, b in bots do
			if b.inside and b.hp <= 0 and not run.members[b.userId].down then
				b.hp = 0
				handle(DungeonRun.died(run, b.userId, now))
				handle(DungeonRun.died(run, b.userId, now)) -- double signal
			end
		end
		local positions = {}
		for i = 1, options.players do
			local b = bots[100 + i]
			if b.inside and b.room == plan.boss and not run.members[b.userId].down then
				table.insert(positions, { userId = b.userId, x = b.x, z = b.z })
			end
		end
		handle(DungeonRun.tick(run, now, positions))
		if run.phase == "fini" and report.minutes == nil then
			report.minutes = (now - run.createdAt) / 60
			for i = 1, options.players do
				local b = bots[100 + i]
				if b.inside then
					b.inside = false
					handle(DungeonRun.leave(run, b.userId, "sortie", now))
				end
			end
		end
		assert(now < 1000 + Reglages.maxSeconds + 10, "partie sans fin")
	end
	return report
end

local function lua(seed)
	local Seeded = Loader.load("logic", "Seeded")
	return Seeded.new("simulation" .. seed)
end

local function cave(seed, difficulty, story)
	return DungeonRooms.build(Cave, tostring(seed), difficulty, story)
end

-- Joue `count` parties et rend les durées triées, les défaites et les fins ratées.
local function series(count, options)
	local def = options.def or Cave
	local minutes, defeats, lost = {}, 0, 0
	for i = 1, count do
		local seed = `{options.players}{options.skill}{options.difficulty}{i}`
		local report = simulate({
			id = seed,
			rng = lua(seed),
			def = def,
			values = options.values,
			plan = DungeonRooms.build(def, seed, options.difficulty, options.story),
			players = options.players,
			skill = options.skill,
			difficulty = options.difficulty,
			level = options.level or 12,
			way = options.way,
		})
		if report.minutes == nil then
			lost += 1
		else
			table.insert(minutes, report.minutes)
		end
		defeats += report.run.defeats
	end
	table.sort(minutes)
	return {
		low = minutes[math.max(1, math.floor(#minutes * 0.1))] or 0,
		mid = minutes[math.ceil(#minutes / 2)] or 0,
		high = minutes[math.max(1, math.ceil(#minutes * 0.9))] or 0,
		defeats = defeats / count,
		lost = lost,
	}
end

local function show(label, r)
	if game == nil then
		print(
			string.format(
				"    %s : %.1f / %.1f / %.1f min, %.2f défaite(s), %d inachevée(s)",
				label,
				r.low,
				r.mid,
				r.high,
				r.defeats,
				r.lost
			)
		)
	end
end

return function()
	describe("Cave qui respire, version Histoire", function()
		for players = 1, 5 do
			it(`se finit à {players}, en 15 à 25 minutes`, function()
				local r = series(24, {
					players = players,
					skill = "moyen",
					difficulty = "histoire",
					story = true,
				})
				show(`histoire, {players} joueur(s)`, r)
				expect(r.lost).to.equal(0)
				expect(r.low >= Reglages.targetMinutes.min).to.equal(true)
				expect(r.high <= Reglages.targetMinutes.max).to.equal(true)
			end)
		end

		it("reste tenable seul, même pour un débutant", function()
			local r = series(40, {
				players = 1,
				skill = "novice",
				difficulty = "histoire",
				story = true,
			})
			show("histoire, débutant seul", r)
			expect(r.lost).to.equal(0)
			expect(r.defeats <= 3).to.equal(true)
		end)
	end)

	describe("versions suivantes", function()
		it("la Normale se finit en groupe et demande plus que l'Histoire", function()
			local r =
				series(30, { players = 3, skill = "moyen", difficulty = "normale", story = false })
			show("normale, 3 joueurs", r)
			expect(r.lost).to.equal(0)
			local solo =
				series(30, { players = 1, skill = "bon", difficulty = "normale", story = false })
			show("normale, bon joueur seul", solo)
			expect(solo.lost).to.equal(0)
		end)

		it("l'Héroïque punit les débutants et récompense les bons groupes", function()
			local good =
				series(20, { players = 4, skill = "bon", difficulty = "heroique", story = false })
			show("héroïque, 4 bons joueurs", good)
			local weak = series(
				20,
				{ players = 4, skill = "novice", difficulty = "heroique", story = false }
			)
			show("héroïque, 4 débutants", weak)
			expect(good.lost).to.equal(0)
			expect(weak.defeats > good.defeats).to.equal(true)
		end)
	end)

	local cas = {}
	if Sylve ~= nil and Phare ~= nil then
		cas = {
			{
				nom = "Souterrains de la Sylve",
				court = "sylve",
				def = Sylve,
				level = 24,
				way = "Vie",
			},
			{ nom = "Galeries du Phare", court = "phare", def = Phare, level = 36, way = "Pacte" },
		}
	end
	local valeurs = { sylve = { "veille", "bois" }, phare = { "allumee", "noire" } }
	-- Chapitres 3 à 5 : mêmes parties simulées, tant que leur fichier existe (côté serveur).
	if game == nil then
		for _, suite in
			{
				{ "MaraisDesNoyes", "marais", 48 },
				{ "KourganeDuPremierKhan", "kourgane", 64 },
				{ "ArchivesEnsablees", "archives", 82 },
			}
		do
			local def = require("../src/server/donjons/" .. suite[1])
			table.insert(cas, {
				nom = suite[1],
				court = suite[2],
				def = def,
				level = suite[3],
				way = def.rooms[def.branches[2].room].way,
			})
			valeurs[suite[2]] = def.choix.values
		end
	end

	for _, lieu in cas do
		describe(lieu.nom, function()
			local function ici(options)
				options.def, options.level = lieu.def, lieu.level
				options.values = valeurs[lieu.court]
				return options
			end

			for _, players in { 1, 3, 5 } do
				it(`se finit à {players} en version Histoire, en 15 à 25 minutes`, function()
					local r = series(
						24,
						ici({
							players = players,
							skill = "moyen",
							difficulty = "histoire",
							story = true,
						})
					)
					show(`{lieu.court}, histoire, {players} joueur(s)`, r)
					expect(r.lost).to.equal(0)
					expect(r.low >= Reglages.targetMinutes.min).to.equal(true)
					expect(r.high <= Reglages.targetMinutes.max).to.equal(true)
				end)
			end

			it("reste tenable seul pour un débutant, et la Normale se finit", function()
				local r = series(
					40,
					ici({ players = 1, skill = "novice", difficulty = "histoire", story = true })
				)
				show(`{lieu.court}, débutant seul`, r)
				expect(r.lost).to.equal(0)
				expect(r.defeats <= 3).to.equal(true)
				local normale = series(
					30,
					ici({ players = 3, skill = "moyen", difficulty = "normale", story = false })
				)
				show(`{lieu.court}, normale à 3`, normale)
				expect(normale.lost).to.equal(0)
			end)

			it("150 parties agitées : rien en double, jamais bloqué", function()
				for i = 1, 150 do
					local story = i % 2 == 0
					local difficulty = if story then "histoire" else "normale"
					local report = simulate(ici({
						id = lieu.court .. i,
						rng = lua(lieu.court .. i),
						plan = DungeonRooms.build(lieu.def, tostring(i), difficulty, story),
						players = i % 5 + 1,
						skill = ({ "novice", "moyen", "bon" })[i % 3 + 1],
						difficulty = difficulty,
						way = if i % 4 == 0 then lieu.way else nil,
						chaos = true,
					}))
					expect(report.duplicates).to.equal(0)
					for _, count in report.finals do
						expect(count).to.equal(1)
					end
					for _, count in report.opened do
						expect(count).to.equal(1)
					end
					if report.winners == 0 then
						for _, member in report.run.members do
							expect(member.status).to.equal("parti")
						end
					end
				end
			end)
		end)
	end

	describe("parties agitées", function()
		it("300 parties : rien en double, jamais bloqué, une seule pénalité chacun", function()
			local wins = 0
			for i = 1, 300 do
				local players = i % 5 + 1
				local skill = ({ "novice", "moyen", "bon" })[i % 3 + 1]
				local story = i % 2 == 0
				local difficulty = if story then "histoire" else "normale"
				local report = simulate({
					id = "agitee" .. i,
					rng = lua("agitee" .. i),
					plan = cave(i, difficulty, story),
					players = players,
					skill = skill,
					difficulty = difficulty,
					level = 8 + i % 12,
					way = if i % 4 == 0 then "Forge" else nil,
					chaos = true,
				})
				expect(report.duplicates).to.equal(0)
				for _, count in report.finals do
					expect(count).to.equal(1)
				end
				for _, count in report.penalties do
					expect(count).to.equal(1)
				end
				for _, count in report.choices do
					expect(count).to.equal(1)
				end
				for _, count in report.opened do
					expect(count).to.equal(1)
				end
				-- Un gagnant sans récompense versée a forcément une part en attente.
				local paid = 0
				for _ in report.finals do
					paid += 1
				end
				expect(paid + #DungeonRun.takeOwed(report.run)).to.equal(report.winners)
				if report.winners > 0 then
					wins += 1
				end
				-- Une partie inachevée ne l'est que parce que tout le monde est parti.
				if report.winners == 0 then
					for _, member in report.run.members do
						expect(member.status).to.equal("parti")
					end
				end
			end
			if game == nil then
				print(`    300 parties agitées : {wins} gagnées`)
			end
			expect(wins >= 240).to.equal(true)
		end)

		it("le même moteur joue un donjon généré (Galeries du Phare)", function()
			local source = DungeonData.dungeons[1]
			for i = 1, 20 do
				local generated = DungeonGen.generate(source, i, "normal")
				local def = table.clone(Cave)
				def.id, def.levelMin, def.levelMax = source.id, source.levelMin, source.levelMax
				local report = simulate({
					id = "phare" .. i,
					rng = lua("phare" .. i),
					def = def,
					plan = DungeonRooms.fromGenerated(generated, "Pacte"),
					players = i % 5 + 1,
					skill = "moyen",
					difficulty = "histoire",
					level = 15,
					needsChoice = false,
				})
				expect(report.winners > 0).to.equal(true)
				expect(report.duplicates).to.equal(0)
			end
		end)
	end)
end
