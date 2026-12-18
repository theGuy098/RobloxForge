--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SeasonEvents = Loader.load("logic", "SeasonEvents")
local SeasonEventData = Loader.load("data", "SeasonEventData")

local function at(year, month, day, hour)
	return SeasonEvents.timeOf(year, month, day) + (hour or 12) * 3600
end

local function activeIds(now)
	local ids = {}
	for _, event in SeasonEvents.active(now) do
		ids[event.id] = true
	end
	return ids
end

local function hasUpcoming(list, id)
	for _, entry in list do
		if entry.id == id then
			return entry
		end
	end
	return nil
end

return function()
	describe("SeasonEvents", function()
		describe("calendrier", function()
			it("ne signale aucun problème dans le calendrier livré", function()
				expect(table.concat(SeasonEvents.validate(), " | ")).to.equal("")
			end)

			it("compte au moins six événements", function()
				expect(#SeasonEventData.events >= 6).to.equal(true)
			end)

			it("donne à chaque événement au moins une quête et un décor", function()
				for _, event in SeasonEventData.events do
					expect(#event.quests >= 1).to.equal(true)
					expect(#event.decor >= 1).to.equal(true)
				end
			end)

			it("borne chaque bonus à +25 %", function()
				for _, event in SeasonEventData.events do
					expect(event.bonus.xp <= 0.25).to.equal(true)
					expect(event.bonus.loot <= 0.25).to.equal(true)
					expect(event.bonus.price <= 0.25).to.equal(true)
				end
			end)

			it("ne donne jamais de bonus négatif", function()
				for _, event in SeasonEventData.events do
					expect(event.bonus.xp >= 0).to.equal(true)
					expect(event.bonus.loot >= 0).to.equal(true)
					expect(event.bonus.price >= 0).to.equal(true)
				end
			end)
		end)

		describe("dates", function()
			it("place le jour zéro au 1er janvier 1970", function()
				local year, month, day = SeasonEvents.dateOf(0)
				expect(year).to.equal(1970)
				expect(month).to.equal(1)
				expect(day).to.equal(1)
			end)

			it("connaît le 1er mars 2000", function()
				expect(SeasonEvents.timeOf(2000, 3, 1)).to.equal(951868800)
			end)

			it("aller-retour exact sur plusieurs années, bissextiles comprises", function()
				local year, month, day = SeasonEvents.dateOf(SeasonEvents.timeOf(2024, 2, 29))
				expect(year).to.equal(2024)
				expect(month).to.equal(2)
				expect(day).to.equal(29)
			end)

			it("compte 1 jour entre le 28 et le 29 février d'une année bissextile", function()
				local gap = SeasonEvents.timeOf(2024, 3, 1) - SeasonEvents.timeOf(2024, 2, 28)
				expect(gap).to.equal(2 * 86400)
			end)

			it("reste cohérent avant l'époque Unix", function()
				local year, month, day = SeasonEvents.dateOf(SeasonEvents.timeOf(1969, 12, 31))
				expect(year).to.equal(1969)
				expect(month).to.equal(12)
				expect(day).to.equal(31)
			end)
		end)

		describe("événements actifs", function()
			it("inclut le premier jour de l'événement", function()
				expect(activeIds(at(2026, 8, 25, 0)).fete_moisson_aureval).to.equal(true)
			end)

			it("exclut la veille du premier jour", function()
				expect(activeIds(at(2026, 8, 24, 23)).fete_moisson_aureval).to.equal(nil)
			end)

			it("inclut le dernier jour de l'événement", function()
				expect(activeIds(at(2026, 9, 5, 23)).fete_moisson_aureval).to.equal(true)
			end)

			it("exclut le lendemain du dernier jour", function()
				expect(activeIds(at(2026, 9, 6, 0)).fete_moisson_aureval).to.equal(nil)
			end)

			it("laisse deux événements se chevaucher", function()
				local ids = activeIds(at(2026, 9, 1))
				expect(ids.fete_moisson_aureval).to.equal(true)
				expect(ids.marche_des_brumes).to.equal(true)
			end)

			it("gère un événement à cheval sur le nouvel an, côté décembre", function()
				expect(activeIds(at(2026, 12, 25)).solstice_de_glace).to.equal(true)
			end)

			it("gère un événement à cheval sur le nouvel an, côté janvier", function()
				expect(activeIds(at(2027, 1, 3)).solstice_de_glace).to.equal(true)
			end)

			it(
				"arrête le solstice après le 5 janvier et n'a pas commencé le 19 décembre",
				function()
					expect(activeIds(at(2027, 1, 6)).solstice_de_glace).to.equal(nil)
					expect(activeIds(at(2026, 12, 19)).solstice_de_glace).to.equal(nil)
				end
			)

			it("ne renvoie rien en juin", function()
				expect(#SeasonEvents.active(at(2026, 6, 15))).to.equal(0)
			end)

			it("est déterministe pour un même instant", function()
				local first = #SeasonEvents.active(at(2026, 10, 5))
				local second = #SeasonEvents.active(at(2026, 10, 5))
				expect(first).to.equal(second)
			end)
		end)

		describe("prochains événements", function()
			it("annonce le solstice comme prochain début le 18 décembre 2026", function()
				local list = SeasonEvents.upcoming(at(2026, 12, 18), 3)
				expect(list[1].id).to.equal("solstice_de_glace")
				expect(list[1].startsAt).to.equal(SeasonEvents.timeOf(2026, 12, 20))
			end)

			it("renvoie au plus n événements", function()
				expect(#SeasonEvents.upcoming(at(2026, 12, 18), 2)).to.equal(2)
			end)

			it("trie les débuts par ordre croissant", function()
				local list = SeasonEvents.upcoming(at(2026, 1, 1), 6)
				for i = 2, #list do
					expect(list[i].startsAt >= list[i - 1].startsAt).to.equal(true)
				end
			end)

			it("donne une fin postérieure au début pour chaque événement", function()
				for _, entry in SeasonEvents.upcoming(at(2026, 3, 1), 6) do
					expect(entry.endsAt > entry.startsAt).to.equal(true)
				end
			end)

			it("termine le solstice le 6 janvier à minuit, fin incluse le 5", function()
				local entry =
					hasUpcoming(SeasonEvents.upcoming(at(2026, 12, 18), 6), "solstice_de_glace")
				expect(entry.endsAt).to.equal(SeasonEvents.timeOf(2027, 1, 6))
			end)

			it(
				"annonce le début de l'année suivante pour un événement déjà en cours",
				function()
					local entry =
						hasUpcoming(SeasonEvents.upcoming(at(2026, 10, 5), 6), "grande_chasse")
					expect(entry.startsAt).to.equal(SeasonEvents.timeOf(2027, 10, 1))
				end
			)
		end)

		describe("bonus cumulés", function()
			it("vaut zéro quand rien n'est actif", function()
				local bonus = SeasonEvents.combinedBonus(at(2026, 6, 15))
				expect(bonus.xp).to.equal(0)
				expect(bonus.loot).to.equal(0)
				expect(bonus.price).to.equal(0)
			end)

			it("additionne les bonus de deux événements qui se chevauchent", function()
				-- 1er septembre : moisson (xp 10 %, butin 10 %) et marché des brumes (butin 5 %, prix 10 %).
				local bonus = SeasonEvents.combinedBonus(at(2026, 9, 1))
				expect(math.abs(bonus.xp - 0.1) < 1e-9).to.equal(true)
				expect(math.abs(bonus.loot - 0.15) < 1e-9).to.equal(true)
				expect(math.abs(bonus.price - 0.1) < 1e-9).to.equal(true)
			end)

			it("plafonne chaque bonus cumulé à +40 %", function()
				-- Trois événements synthétiques à +25 % d'XP sur le même jour : 75 % avant plafond.
				local synthetic = {}
				for i = 1, 3 do
					table.insert(synthetic, {
						id = `test_cumul_{i}`,
						name = "Test",
						startMonth = 7,
						startDay = 1,
						endMonth = 7,
						endDay = 31,
						bonus = { xp = 0.25, loot = 0, price = 0 },
						quests = { "test" },
						rewards = { cosmetic = "test" },
						decor = { "test" },
					})
				end
				local original = SeasonEventData.events
				local merged = {}
				for _, event in original do
					table.insert(merged, event)
				end
				for _, event in synthetic do
					table.insert(merged, event)
				end
				SeasonEventData.events = merged
				local bonus = SeasonEvents.combinedBonus(at(2026, 7, 10))
				SeasonEventData.events = original
				expect(math.abs(bonus.xp - 0.4) < 1e-9).to.equal(true)
			end)
		end)

		describe("validation", function()
			local function sample(overrides)
				local event = {
					id = "essai",
					name = "Essai",
					startMonth = 2,
					startDay = 29,
					endMonth = 3,
					endDay = 1,
					bonus = { xp = 0.1, loot = 0.1, price = 0 },
					quests = { "q" },
					rewards = { cosmetic = "c" },
					decor = { "d" },
				}
				for key, value in overrides do
					event[key] = value
				end
				return event
			end

			it("accepte le 29 février", function()
				expect(#SeasonEvents.validateEvent(sample({}))).to.equal(0)
			end)

			it("refuse un mois inexistant", function()
				expect(#SeasonEvents.validateEvent(sample({ startMonth = 13 })) > 0).to.equal(true)
			end)

			it("refuse le 30 février", function()
				expect(#SeasonEvents.validateEvent(sample({ startMonth = 2, startDay = 30 })) > 0).to.equal(
					true
				)
			end)

			it("refuse un bonus supérieur à +25 %", function()
				local event = sample({ bonus = { xp = 0.3, loot = 0, price = 0 } })
				expect(#SeasonEvents.validateEvent(event) > 0).to.equal(true)
			end)

			it("refuse un événement sans quête", function()
				expect(#SeasonEvents.validateEvent(sample({ quests = {} })) > 0).to.equal(true)
			end)

			it("refuse un événement sans identifiant", function()
				expect(#SeasonEvents.validateEvent({ name = "X" }) > 0).to.equal(true)
			end)
		end)
	end)
end
