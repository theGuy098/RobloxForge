--!nocheck
-- Règles pures des donjons : plans, souffle, énigmes, participation, boss, progrès, et cohérence des fiches.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function donjon(name)
	if game ~= nil then
		return require(
			game:GetService("ReplicatedStorage").Shared.data.donjons:WaitForChild(name) :: any
		)
	end
	return require("../src/shared/data/donjons/" .. name)
end
local Cave, Reglages, Reapparition =
	donjon("CaveQuiRespire"), donjon("Reglages"), donjon("Reapparition")
local Bestiary = Loader.load("data", "Bestiary")
local MaterialData = Loader.load("data", "MaterialData")
local ConsumableCatalog = Loader.load("data", "ConsumableData")
local BossPhases = Loader.load("logic", "BossPhases")
local DungeonBoss = Loader.load("logic", "DungeonBoss")
local DungeonBreath = Loader.load("logic", "DungeonBreath")
local DungeonLedger = Loader.load("logic", "DungeonLedger")
local DungeonProgress = Loader.load("logic", "DungeonProgress")
local DungeonPuzzle = Loader.load("logic", "DungeonPuzzle")
local DungeonRooms = Loader.load("logic", "DungeonRooms")
local GameEventMap = Loader.load("logic", "GameEventMap")

local function half()
	return 0.5
end

local function fight(players)
	return DungeonBoss.new(
		Cave.boss,
		{ players = players or 1, health = 1000, damage = 1, x = 0, z = 0 },
		0
	)
end

return function()
	describe("plans", function()
		it("200 graines : aucun chevauchement, repos avant le boss, mêmes extrémités", function()
			local seen = {}
			for i = 1, 200 do
				local plan = DungeonRooms.build(Cave, tostring(i), "normale", false)
				expect(#DungeonRooms.problems(plan)).to.equal(0)
				expect(plan.path[1]).to.equal("escalier")
				expect(plan.boss).to.equal("chambre")
				expect(table.find(plan.path, "lampes") ~= nil).to.equal(true)
				seen[table.concat(plan.path, ">")] = true
			end
			local count = 0
			for _ in seen do
				count += 1
			end
			expect(count > 50).to.equal(true) -- les salles changent vraiment
		end)

		it(
			"la première visite est toujours la même, et la graine suffit à refaire un plan",
			function()
				local a = DungeonRooms.build(Cave, "a", "histoire", true)
				local b = DungeonRooms.build(Cave, "b", "histoire", true)
				expect(table.concat(a.path)).to.equal(table.concat(b.path))
				expect(#DungeonRooms.problems(a)).to.equal(0)
				local c = DungeonRooms.build(Cave, "c", "normale", false)
				local d = DungeonRooms.build(Cave, "c", "normale", false)
				expect(table.concat(c.path)).to.equal(table.concat(d.path))
			end
		)

		it("une seule salle à voie, facultative", function()
			local plan = DungeonRooms.build(Cave, "a", "histoire", true)
			local ways = 0
			for _, room in plan.rooms do
				if room.way ~= nil then
					ways += 1
					expect(room.required).to.equal(false)
				end
			end
			expect(ways).to.equal(1)
		end)
	end)

	describe("souffle et énigmes", function()
		it("le souffle suit son cycle, sans trou", function()
			local cycle = Cave.breath
			expect(DungeonBreath.at(cycle, 0, 0).phase).to.equal("inspire")
			expect(DungeonBreath.at(cycle, 0, cycle.inspire + 0.1).phase).to.equal("retient")
			local out = DungeonBreath.at(cycle, 0, cycle.inspire + cycle.retient + 0.1)
			expect(out.phase).to.equal("expire")
			expect(out.push > 0).to.equal(true)
			expect(DungeonBreath.at(cycle, 0, DungeonBreath.period(cycle) * 3).phase).to.equal(
				"inspire"
			)
		end)

		it("rythme : seule la pause du souffle allume", function()
			local state = DungeonPuzzle.new({ kind = "rythme", keys = { "a", "b" } }, half, 0)
			expect(DungeonPuzzle.act(state, 1, "a", "expire", 1)).to.equal("eteint")
			expect(DungeonPuzzle.act(state, 1, "a", "retient", 1)).to.equal("allume")
			expect(DungeonPuzzle.act(state, 1, "a", "retient", 1)).to.equal("deja")
			expect(DungeonPuzzle.act(state, 1, "pirate", "retient", 1)).to.equal("inconnu")
			expect(DungeonPuzzle.act(state, 1, "b", "retient", 1)).to.equal("resolu")
		end)

		it(
			"ordre : une erreur recommence ; maintien : jamais plus de mains que de joueurs",
			function()
				local order =
					DungeonPuzzle.new({ kind = "ordre", keys = { "a", "b", "c" } }, half, 0)
				expect(DungeonPuzzle.act(order, 1, order.order[1], "", 1)).to.equal("allume")
				expect(DungeonPuzzle.act(order, 1, order.order[3], "", 1)).to.equal("eteint")
				expect(order.step).to.equal(0)
				local hold =
					DungeonPuzzle.new({ kind = "maintien", keys = { "a", "b", "c" } }, half, 0)
				expect(DungeonPuzzle.act(hold, 1, "a", "", 2)).to.equal("allume")
				expect(DungeonPuzzle.act(hold, 1, "b", "", 2)).to.equal("allume") -- il a lâché « a »
				expect(DungeonPuzzle.act(hold, 2, "a", "", 2)).to.equal("resolu")
				local alone = DungeonPuzzle.new({ kind = "maintien", keys = { "a", "b" } }, half, 0)
				DungeonPuzzle.act(alone, 1, "a", "", 1)
				expect(DungeonPuzzle.act(alone, 1, "b", "", 1)).to.equal("resolu")
			end
		)

		it("aide une fois, puis cède", function()
			local state = DungeonPuzzle.new({ kind = "ordre", keys = { "a" } }, half, 0)
			expect(DungeonPuzzle.tick(state, 61, 60, 240)).to.equal("indice")
			expect(DungeonPuzzle.tick(state, 62, 60, 240)).to.equal(nil)
			expect(DungeonPuzzle.tick(state, 240, 60, 240)).to.equal("secours")
		end)
	end)

	describe("participation", function()
		it(
			"récompense le soigneur et tous les frappeurs, pas le passant, une seule fois",
			function()
				local ledger = DungeonLedger.new()
				DungeonLedger.damage(ledger, 3, 500)
				DungeonLedger.damage(ledger, 1, 480)
				DungeonLedger.damage(ledger, 4, 10)
				DungeonLedger.support(ledger, 2)
				DungeonLedger.damage(ledger, 9, 0 / 0)
				DungeonLedger.damage(ledger, 9, math.huge)
				expect(table.concat(DungeonLedger.close(ledger), ",")).to.equal("1,2,3")
				expect(#DungeonLedger.close(ledger)).to.equal(0)
			end
		)
	end)

	describe("boss", function()
		it("a des phases valides et des gestes complets", function()
			expect(#BossPhases.problems({ id = Cave.boss.id, phases = Cave.boss.phases })).to.equal(
				0
			)
			for _, phase in Cave.boss.phases do
				for _, name in phase.attacks do
					local skill = Cave.boss.skills[name]
					-- Geste, son et zone au sol ; 0,9 s de préavis au moins, pour le pouce.
					expect(skill.gesture ~= nil and skill.sound ~= nil).to.equal(true)
					expect(#skill.shapes > 0 and skill.windup >= 0.9).to.equal(true)
				end
			end
		end)

		it(
			"dort, se réveille au premier coup sans être blessé, et se rendort sans mourir",
			function()
				local boss = fight()
				local taken, events = DungeonBoss.hurt(boss, 500, 0)
				expect(taken).to.equal(0)
				expect(events[1].kind).to.equal("reveil")
				local last
				for now = 1, 200 do
					local _, list = DungeonBoss.hurt(boss, 100, now)
					for _, event in list do
						last = event.kind
					end
				end
				expect(last).to.equal("calme")
				expect(boss.health > 0).to.equal(true)
				expect((DungeonBoss.hurt(boss, 100, 300))).to.equal(0)
			end
		)

		it("annonce avant de frapper ; sortir de la zone ou parer suffit", function()
			local boss = fight()
			DungeonBoss.wake(boss, 0)
			local target = { userId = 1, x = 0, z = -10 }
			local announced, struck
			for i = 1, 60 do
				for _, event in DungeonBoss.tick(boss, i * 0.1, { target }) do
					if event.kind == "annonce" and announced == nil then
						announced = i * 0.1
					elseif event.kind == "coup" and struck == nil then
						struck = i * 0.1
						expect(event.hits[1]).to.equal(1)
						expect(event.damage <= 0.6).to.equal(true)
					end
				end
			end
			expect(struck - announced >= 1).to.equal(true)
			-- Même combat, le joueur s'écarte dès l'annonce.
			boss = fight()
			DungeonBoss.wake(boss, 0)
			local safe = { userId = 1, x = 0, z = -10 }
			local hits = 0
			for i = 1, 50 do
				for _, event in DungeonBoss.tick(boss, i * 0.1, { safe }) do
					if event.kind == "annonce" then
						safe = { userId = 1, x = 400, z = 400 }
					elseif event.kind == "coup" then
						hits += #event.hits
					end
				end
			end
			expect(hits).to.equal(0)
			-- La parade coupe l'attaque en cours.
			boss = fight()
			DungeonBoss.wake(boss, 0)
			for i = 1, 40 do
				DungeonBoss.tick(boss, i * 0.1, { target })
			end
			DungeonBoss.stagger(boss, 4)
			expect(#boss.zones).to.equal(0)
			expect(boss.readyAt >= 6.5).to.equal(true)
		end)

		it("grossit avec le groupe et s'allège si l'on part, jamais l'inverse", function()
			local boss = fight(5)
			local full = boss.maxHealth
			expect(full > 1000 and full < 5000).to.equal(true)
			DungeonBoss.lighten(boss, 2)
			expect(boss.maxHealth < full).to.equal(true)
			local light = boss.maxHealth
			DungeonBoss.lighten(boss, 5)
			expect(boss.maxHealth).to.equal(light)
		end)
	end)

	describe("progrès au profil", function()
		it("compte les victoires, ouvre les difficultés, survit à un drapeau abîmé", function()
			local data = { level = 12, storyFlags = { donjon_cave_qui_respire = "n'importe quoi" } }
			expect(DungeonProgress.read(data, Cave.id).wins).to.equal(0)
			expect((DungeonProgress.canEnter(data, Cave, "histoire"))).to.equal(true)
			expect((DungeonProgress.canEnter(data, Cave, "normale"))).to.equal(false)
			expect(DungeonProgress.recordWin(data, Cave.id, "histoire", true, 1800000000)).to.equal(
				true
			)
			expect((DungeonProgress.canEnter(data, Cave, "normale"))).to.equal(true)
			expect((DungeonProgress.canEnter(data, Cave, "heroique"))).to.equal(false)
			expect((DungeonProgress.canEnter(data, Cave, "inconnue"))).to.equal(false)
			-- Rejouer plus facile ne fait pas perdre le rang.
			DungeonProgress.recordWin(data, Cave.id, "normale", false, 1800000100)
			DungeonProgress.recordWin(data, Cave.id, "histoire", false, 1800000200)
			local progress = DungeonProgress.read(data, Cave.id)
			expect(progress.wins).to.equal(3)
			expect(progress.best).to.equal(2)
			expect(progress.lastBossAt).to.equal(1800000000)
			expect(#data.storyFlags.donjon_cave_qui_respire <= 32).to.equal(true) -- borne du profil
		end)

		it("un choix ne se change pas", function()
			local data = { storyFlags = {} }
			local values = { "tue", "libre" }
			expect((DungeonProgress.choose(data, "dormeur", "autre", values))).to.equal(false)
			expect((DungeonProgress.choose(data, "dormeur", "libre", values))).to.equal(true)
			expect((DungeonProgress.choose(data, "dormeur", "tue", values))).to.equal(false)
			expect(data.storyFlags.dormeur).to.equal("libre")
		end)

		it("les faits émis sont connus du reste du jeu", function()
			for _, fact in
				{
					{ "dungeonCleared", { target = Cave.id } },
					{ "choiceMade", { target = "dormeur", value = "tue" } },
					{ "monsterKilled", { species = "gelatin" } },
				}
			do
				local plan, reason = GameEventMap.plan(fact[1], fact[2])
				expect(reason).to.equal(nil)
				expect(plan ~= nil).to.equal(true)
			end
		end)
	end)

	describe("fiches", function()
		local species, bosses = {}, {}
		for _, zone in Bestiary.zones do
			for _, entry in zone.species do
				species[entry.id] = true
			end
			for _, entry in zone.bosses or {} do
				bosses[entry.id] = true
			end
		end

		-- La Sylve est côté serveur : hors de portée des tests partagés dans Studio.
		local tous = { Cave }
		if game == nil then
			table.insert(tous, require("../src/server/donjons/SouterrainsDeLaSylve"))
			table.insert(tous, require("../src/server/donjons/GaleriesDuPhare"))
		end

		it("la Sylve a des plans sains, un boss lisible et ses deux textes par choix", function()
			if game ~= nil then
				return
			end
			local Sylve = tous[2]
			local Choix = require("../src/server/donjons/DungeonChoix")
			local Textes = require("../src/shared/data/textes/Donjon")
			for i = 1, 100 do
				local plan = DungeonRooms.build(Sylve, tostring(i), "normale", i % 2 == 0)
				expect(#DungeonRooms.problems(plan)).to.equal(0)
				expect(table.find(plan.path, "pierres") ~= nil).to.equal(true)
			end
			expect(#BossPhases.problems({ id = Sylve.boss.id, phases = Sylve.boss.phases })).to.equal(
				0
			)
			for _, phase in Sylve.boss.phases do
				for _, name in phase.attacks do
					local skill = Sylve.boss.skills[name]
					expect(skill.gesture ~= nil and skill.sound ~= nil).to.equal(true)
					expect(#skill.shapes > 0 and skill.windup >= 0.9).to.equal(true)
				end
			end
			for _, def in tous do
				local choice = Choix[def.id]
				for _, value in choice.values do
					for _, key in choice.labels[value] do
						expect(Textes.fr[key] ~= nil and Textes.en[key] ~= nil).to.equal(true)
					end
				end
			end
		end)

		it("le Phare : plans sains, boss à trois temps lisibles, plafonds de la Sylve", function()
			if game ~= nil then
				return
			end
			local Sylve, Phare = tous[2], tous[3]
			for i = 1, 100 do
				local plan = DungeonRooms.build(Phare, tostring(i), "normale", i % 2 == 0)
				expect(#DungeonRooms.problems(plan)).to.equal(0)
				expect(table.find(plan.path, "vannes") ~= nil).to.equal(true)
			end
			expect(#BossPhases.problems({ id = Phare.boss.id, phases = Phare.boss.phases })).to.equal(
				0
			)
			expect(#Phare.boss.phases).to.equal(3)
			for _, phase in Phare.boss.phases do
				for _, name in phase.attacks do
					local skill = Phare.boss.skills[name]
					expect(skill.gesture ~= nil and skill.sound ~= nil).to.equal(true)
					expect(#skill.shapes > 0 and skill.windup >= 0.9).to.equal(true)
				end
			end
			local function plafond(rows)
				local total = 0
				for _, row in rows do
					total += row.max
				end
				return total
			end
			local a, b = Phare.rewards, Sylve.rewards
			expect(a.kills <= b.kills and a.bossDelaySeconds >= b.bossDelaySeconds).to.equal(true)
			for _, difficulty in Reglages.difficultyOrder do
				expect(plafond(a.boss[difficulty]) <= plafond(b.boss[difficulty])).to.equal(true)
			end
			expect(plafond(a.chest) <= plafond(b.chest)).to.equal(true)
			expect(plafond(a.way) <= plafond(b.way)).to.equal(true)
		end)

		it("chaque choix de donjon a ses textes dans les deux langues", function()
			if game ~= nil then
				return
			end
			local Choix = require("../src/server/donjons/DungeonChoix")
			local Entrees = require("../src/server/donjons/DungeonEntrees")
			local Textes = require("../src/shared/data/textes/Donjon")
			for _, def in tous do
				expect(Entrees[def.id]).to.be.ok()
				for _, value in Choix[def.id].values do
					for _, key in Choix[def.id].labels[value] do
						expect(Textes.fr[key] ~= nil and Textes.en[key] ~= nil).to.equal(true)
					end
				end
			end
		end)

		it("les donjons ne citent que des espèces, matières et salles qui existent", function()
			for _, fiche in tous do
				for _, room in fiche.rooms do
					for _, wave in room.waves or {} do
						expect(species[wave[1]]).to.equal(true)
					end
				end
				local lists = { fiche.rewards.chest, fiche.rewards.way }
				for _, difficulty in Reglages.difficultyOrder do
					table.insert(lists, fiche.rewards.boss[difficulty])
				end
				for _, list in lists do
					for _, row in list do
						expect(MaterialData.byId[row.id] ~= nil).to.equal(true)
					end
				end
				for _, id in fiche.replay.pool do
					expect(fiche.rooms[id] ~= nil).to.equal(true)
				end
				local known = false
				for _, item in
					ConsumableCatalog.consumables or ConsumableCatalog.items or ConsumableCatalog
				do
					if type(item) == "table" and item.id == Reglages.heroicPreparation.item then
						known = true
					end
				end
				expect(known).to.equal(true)
			end
		end)

		it("chaque boss du bestiaire a son délai, bien plus long qu'un monstre", function()
			for id in bosses do
				expect((Reapparition.bosses[id] or Reapparition.default) >= 600).to.equal(true)
			end
			for id in Reapparition.bosses do
				expect(bosses[id]).to.equal(true)
			end
		end)

		it(
			"dix autres donjons, onze en tout, niveaux qui se suivent, trois voies présentes",
			function()
				if game ~= nil then
					return -- fiches côté serveur, hors de portée des tests partagés
				end
				local Fiches = require("../src/server/donjons/DungeonFiches")
				expect(#Fiches.list).to.equal(10)
				local ways, previous = { [Cave.rooms.four_mure.way] = 1 }, Cave.levelMax
				for _, fiche in Fiches.list do
					expect(fiche.levelMin >= previous).to.equal(true)
					expect(fiche.levelMax > fiche.levelMin).to.equal(true)
					previous = fiche.levelMax
					ways[fiche.way] = (ways[fiche.way] or 0) + 1
					expect(table.find(DungeonPuzzle.KINDS, fiche.puzzle.kind) ~= nil).to.equal(true)
				end
				expect(previous).to.equal(200)
				for _, way in { "Forge", "Pacte", "Vie" } do
					expect((ways[way] or 0) >= 3).to.equal(true)
				end
			end
		)

		it("chaque texte d'un donjon existe en français et en anglais", function()
			local Textes = if game ~= nil
				then require(
					game:GetService("ReplicatedStorage").Shared.data.textes:WaitForChild("Donjon") :: any
				)
				else require("../src/shared/data/textes/Donjon")
			local keys = {}
			for _, fiche in tous do
				table.insert(keys, fiche.nameKey)
				table.insert(keys, fiche.boss.nameKey)
				table.insert(keys, fiche.boss.calmText)
				table.insert(keys, fiche.texts.indice)
				table.insert(keys, fiche.texts.action)
				table.insert(keys, fiche.texts.object)
				if fiche.texts.chant then
					table.insert(keys, fiche.texts.chant)
				end
				for _, result in { "allume", "eteint", "resolu" } do
					table.insert(keys, `{fiche.texts.enigme}_{result}`)
				end
				for _, room in fiche.rooms do
					table.insert(keys, room.nameKey)
				end
				for _, skill in fiche.boss.skills do
					table.insert(keys, skill.name)
				end
				for _, phase in fiche.boss.phases do
					table.insert(keys, phase.announce)
				end
			end
			for _, reason in
				{
					"complet",
					"place",
					"difficulte_fermee",
					"preparation",
					"loin",
					"deja_dedans",
					"abandonne",
					"deja_fini",
				}
			do
				table.insert(keys, "donjon_refus_" .. reason)
			end
			for _, key in keys do
				if Textes.fr[key] == nil or Textes.en[key] == nil then
					error("texte manquant : " .. key)
				end
			end
		end)
	end)
end
