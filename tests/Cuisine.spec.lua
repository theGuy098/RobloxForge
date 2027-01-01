--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Cuisine = Loader.load("logic", "Cuisine")
local CuisineSession = Loader.load("logic", "CuisineSession")
local Repas = Loader.load("logic", "Repas")
local Progression = Loader.load("logic", "Progression")
local CarteRelief = Loader.load("logic", "CarteRelief")
local GatherSpots = Loader.load("logic", "GatherSpots")
local Region = Loader.load("logic", "Region")
local Carte = Loader.load("data", "carte")
local GatherRegions = Loader.load("data", "GatherRegions")
local ConsumableCatalog = Loader.load("data", "ConsumableCatalog")
local Crafting = Loader.load("logic", "Crafting")
local CuisineData = Loader.load("data", "CuisineData")
local CraftingData = Loader.load("data", "CraftingData")
local MaterialData = Loader.load("data", "MaterialData")
local ConsumableData = Loader.load("data", "ConsumableData")
local CraftRecipeData = Loader.load("data", "CraftRecipeData")
local ProgressionData = Loader.load("data", "ProgressionData")
local ShopData = Loader.load("data", "ShopData")
local StatusData = Loader.load("data", "StatusData")
local Textes = Loader.load("data", "textes/Cuisine")

local T = CuisineData.table

-- Toutes les sélections possibles (4 x 4 x 3 x 4).
local function allSelections()
	local list = {}
	for _, base in CuisineData.choices.base do
		for _, garniture in CuisineData.choices.garniture do
			for _, cuisson in CuisineData.choices.cuisson do
				for _, touche in CuisineData.choices.touche do
					table.insert(list, {
						base = base.id,
						garniture = garniture.id,
						cuisson = cuisson.id,
						touche = touche.id,
					})
				end
			end
		end
	end
	return list
end

local function soup()
	return { base = "legumes", garniture = "herbe", cuisson = "mijoter", touche = "sel" }
end

local function stock(selection)
	local bag = {}
	for _, need in Cuisine.inputs(selection) do
		bag[need.id] = need.count
	end
	return bag
end

local function newProfile(bag)
	return { materials = bag or {}, skills = {}, collection = {}, level = 5 }
end

-- Un plat prêt tel que la table le reçoit.
local function dishOf(selection)
	return Cuisine.result(selection, 1)
end

-- Joue un repas complet à `players` convives (identifiants 1 à players) et renvoie les événements « servi ».
local function mealWith(players, dishes, village)
	local t = Repas.new("table_du_village", village ~= false)
	local now = 0
	for index, selection in dishes do
		local result = dishOf(selection)
		local ok = Repas.place(t, 100 + index, result.dish, result, now)
		assert(ok, "plat refusé")
	end
	for id = 1, players do
		local ok = Repas.sit(t, id, now)
		assert(ok, "siège refusé pour " .. id)
	end
	local events = Repas.step(t, now + T.gatherSeconds + 1)
	local served
	for _, step in { T.mealSeconds + 1 } do
		local later = Repas.step(t, now + T.gatherSeconds + 1 + step)
		for _, event in later do
			if event.kind == "served" then
				served = event
			end
		end
	end
	return t, events, served
end

return function()
	describe("le premier plat du Val d'Aube", function()
		local region = GatherRegions.get("val_d_aube")

		it("la proposition de départ se cuisine avec la récolte seule, au niveau 1", function()
			local selection = CuisineData.defaults
			local reader = CarteRelief.new(Carte)
			local bag = {}
			for _, need in Cuisine.inputs(selection) do
				-- Un gisement du Val donne la matière dès le niveau 1 et à toute heure...
				local kinds = {}
				for kind, cfg in region.kinds do
					for _, item in cfg.pool do
						if item.id == need.id and item.minLevel == nil and item.hours == nil then
							kinds[kind] = true
						end
					end
				end
				expect(next(kinds) ~= nil).to.equal(true)
				-- ... et il y en a à moins de 600 studs de la place.
				local ctx =
					{ reader = reader, region = region, regionAt = Region.regionAt, seed = "val" }
				local found = false
				local cx0 = math.floor(region.center[1] / region.cell)
				local cz0 = math.floor(region.center[2] / region.cell)
				for cx = cx0 - 4, cx0 + 4 do
					for cz = cz0 - 4, cz0 + 4 do
						for _, node in GatherSpots.cell(ctx, cx, cz) do
							found = found or kinds[node.kind] == true
						end
					end
				end
				expect(found).to.equal(true)
				bag[need.id] = need.count
			end
			local profile = newProfile(bag)
			local session = CuisineSession.new()
			local ok, reason, seconds =
				CuisineSession.begin(session, profile, selection, false, false, 0)
			expect(reason).to.equal(nil)
			expect(ok).to.equal(true)
			local done = CuisineSession.finish(session, profile, seconds, CraftingData, 10)
			expect(done).to.equal(true)
		end)
	end)

	describe("trois plats qui attendent", function()
		it(
			"refuse d'en cuire un quatrième : aucun plat ne disparaît, rien n'est débité",
			function()
				local session = CuisineSession.new()
				local profile = newProfile({})
				local function fill()
					for id, count in stock(soup()) do
						profile.materials[id] = count
					end
				end
				for n = 1, CuisineData.readyMax do
					fill()
					expect((CuisineSession.begin(session, profile, soup(), false, false, n * 30))).to.equal(
						true
					)
					expect((CuisineSession.finish(session, profile, n * 30 + 20, CraftingData, 10))).to.equal(
						true
					)
				end
				fill()
				local ok, reason = CuisineSession.begin(session, profile, soup(), false, false, 200)
				expect(ok).to.equal(false)
				expect(reason).to.equal("ready_full")
				local ready = CuisineSession.readyList(session, 200)
				expect(#ready).to.equal(CuisineData.readyMax)
				expect(ready[1].n).to.equal(1)
				expect(Textes.fr.cuisine_refus_prets_pleins ~= nil).to.equal(true)
				expect(Textes.en.cuisine_refus_prets_pleins ~= nil).to.equal(true)
			end
		)
	end)

	describe("ce que la page annonce", function()
		it("chaque effet possible a son texte et un attribut lu par le jeu", function()
			local known = {}
			for _, stat in CuisineData.effects do
				known[stat] = true
				expect(Textes.fr["cuisine_effet_" .. stat] ~= nil).to.equal(true)
				expect(Textes.en["cuisine_effet_" .. stat] ~= nil).to.equal(true)
			end
			for _, selection in allSelections() do
				local result = Cuisine.result(selection, CuisineData.qualityMax)
				for _, entry in result.stats do
					expect(known[entry.stat]).to.equal(true)
				end
				for _, entry in Cuisine.effects(result.stats) do
					expect(entry.amount <= CuisineData.statMax).to.equal(true)
				end
			end
		end)

		it("les 30 grillades s'accordent avec leur poisson", function()
			local count = 0
			for _, row in ConsumableCatalog do
				if string.sub(row[1], 1, 12) == "plat_grille_" then
					count += 1
					local name = row[2]
					local feminine = false
					for _, start in
						{
							"Carpe",
							"Truite",
							"Perche",
							"Anguille",
							"Sardine",
							"Morue",
							"Dorade",
							"Sole",
							"Raie",
							"Tanche",
							"Lamproie",
							"Crevette",
							"Moule",
							"Huître",
							"Méduse",
							"Algue",
							"Perle",
						}
					do
						feminine = feminine or string.sub(name, 1, #start) == start
					end
					local ending = if feminine then " grillée" else " grillé"
					expect(string.sub(name, -#ending)).to.equal(ending)
				end
			end
			expect(count).to.equal(30)
		end)
	end)

	describe("CuisineData : les seize plats", function()
		it(
			"a seize plats, tous différents, avec nom et phrase en français et en anglais",
			function()
				expect(#CuisineData.dishes).to.equal(16)
				local seen = {}
				for _, dish in CuisineData.dishes do
					expect(seen[dish.id]).to.equal(nil)
					seen[dish.id] = true
					for _, language in { "fr", "en" } do
						local name = Textes[language]["cuisine_plat_" .. dish.id]
						local phrase = Textes[language]["cuisine_plat_" .. dish.id .. "_phrase"]
						expect(type(name) == "string" and #name > 0).to.equal(true)
						expect(type(phrase) == "string" and #phrase > 0 and #phrase <= 160).to.equal(
							true
						)
					end
				end
			end
		)

		it("a les mêmes clés de texte en français et en anglais", function()
			for key in Textes.fr do
				expect(Textes.en[key] ~= nil).to.equal(true)
			end
			for key in Textes.en do
				expect(Textes.fr[key] ~= nil).to.equal(true)
			end
		end)

		it("nomme chaque choix dans les deux langues", function()
			for _, step in CuisineData.steps do
				expect(Textes.fr["cuisine_etape_" .. step] ~= nil).to.equal(true)
				for _, choice in CuisineData.choices[step] do
					expect(Textes.fr["cuisine_" .. step .. "_" .. choice.id] ~= nil).to.equal(true)
					expect(Textes.en["cuisine_" .. step .. "_" .. choice.id] ~= nil).to.equal(true)
				end
			end
			for _, choice in CuisineData.choices.cuisson do
				expect(Textes.fr["cuisine_gout_" .. choice.id] ~= nil).to.equal(true)
			end
		end)

		it("a les phrases des habitants", function()
			for who, count in CuisineData.villagerLines do
				for index = 1, count do
					expect(Textes.fr[`cuisine_hab_{who}_{index}`] ~= nil).to.equal(true)
					expect(Textes.en[`cuisine_hab_{who}_{index}`] ~= nil).to.equal(true)
				end
			end
		end)

		it("n'utilise que des ingrédients et des états qui existent", function()
			local materials = {}
			for _, material in MaterialData.materials do
				materials[material.id] = true
			end
			local statuses = {}
			for _, status in StatusData.list do
				statuses[status.id] = status.category
			end
			for _, step in CuisineData.steps do
				for _, choice in CuisineData.choices[step] do
					for _, input in choice.inputs do
						expect(materials[input.id]).to.equal(true)
					end
					if choice.status then
						expect(statuses[choice.status]).to.equal("bénéfique")
					end
				end
			end
		end)

		it("coûte trois ou quatre ingrédients en moyenne", function()
			local total, count = 0, 0
			for _, selection in allSelections() do
				total += Cuisine.cost(selection)
				count += 1
			end
			local mean = total / count
			expect(mean >= 3 and mean <= CuisineData.xpLine.ressource_par_geste).to.equal(true)
		end)

		it("a des gestes pour chaque cuisson et des sons nommés", function()
			for _, choice in CuisineData.choices.cuisson do
				expect(CuisineData.gestures[CuisineData.cookGesture[choice.id]] ~= nil).to.equal(
					true
				)
			end
			for _, gesture in CuisineData.gestures do
				expect(CuisineData.sounds[gesture.sound] ~= nil).to.equal(true)
			end
		end)
	end)

	describe("Cuisine : aucune recette ratée", function()
		it("réussit les 192 combinaisons, avec un bonus modeste et une durée bornée", function()
			for _, selection in allSelections() do
				for quality = 1, CuisineData.qualityMax do
					local result = Cuisine.result(selection, quality)
					expect(result ~= nil).to.equal(true)
					expect(Cuisine.dish(result.dish) ~= nil).to.equal(true)
					for _, entry in result.stats do
						expect(entry.amount > 0 and entry.amount <= CuisineData.statMax).to.equal(
							true
						)
					end
					expect(
						result.duration >= CuisineData.durationMin
							and result.duration <= CuisineData.durationMax
					).to.equal(true)
				end
			end
		end)

		it("donne le même plat quelle que soit la cuisson, mais pas le même goût", function()
			local a = Cuisine.result(
				{ base = "viande", garniture = "herbe", cuisson = "mijoter", touche = "sel" },
				1
			)
			local b = Cuisine.result(
				{ base = "viande", garniture = "herbe", cuisson = "griller", touche = "sel" },
				1
			)
			expect(a.dish).to.equal(b.dish)
			expect(b.stats[1].amount > a.stats[1].amount).to.equal(true)
			expect(a.duration > b.duration).to.equal(true)
		end)

		it("resserre la fourchette à chaque choix", function()
			local none = Cuisine.range({})
			local one = Cuisine.range({ base = "viande" })
			local two = Cuisine.range({ base = "viande", garniture = "herbe" })
			local full = Cuisine.range(soup())
			expect(none.dishes).to.equal(16)
			expect(one.dishes).to.equal(4)
			expect(two.dishes).to.equal(1)
			expect(full.dishes).to.equal(1)
			local function width(range)
				return range.amountMax - range.amountMin
			end
			expect(width(none) >= width(one)).to.equal(true)
			expect(width(one) >= width(two)).to.equal(true)
			expect(width(two) >= width(full)).to.equal(true)
			expect(width(full)).to.equal(0)
		end)

		it("refuse une sélection incomplète ou inconnue", function()
			expect(Cuisine.result({ base = "viande" }, 1)).to.equal(nil)
			local bad = soup()
			bad.touche = "inconnue"
			expect(Cuisine.isComplete(bad)).to.equal(false)
		end)
	end)

	describe("CuisineSession : cuisiner", function()
		it("commence, attend le temps de cuisson, puis finit et débite", function()
			local session = CuisineSession.new()
			local profile = newProfile(stock(soup()))
			local ok, _, seconds = CuisineSession.begin(session, profile, soup(), false, false, 100)
			expect(ok).to.equal(true)
			expect(seconds).to.equal(12)
			local early = CuisineSession.finish(session, profile, 101, CraftingData, 10)
			expect(early).to.equal(false)
			local done, _, finished = CuisineSession.finish(session, profile, 112, CraftingData, 10)
			expect(done).to.equal(true)
			expect(finished.new).to.equal(true)
			expect(finished.skillXp > 0).to.equal(true)
			for _, count in profile.materials do
				expect(count).to.equal(0)
			end
			expect(#CuisineSession.readyList(session, 113)).to.equal(1)
		end)

		it("refuse sans ingrédients et ne débite rien", function()
			local session = CuisineSession.new()
			local profile = newProfile({})
			local ok, reason = CuisineSession.begin(session, profile, soup(), false, false, 0)
			expect(ok).to.equal(false)
			expect(reason).to.equal("missing_ingredients")
		end)

		it("refuse un plat au-dessus du niveau de métier", function()
			local session = CuisineSession.new()
			local selection =
				{ base = "viande", garniture = "herbe", cuisson = "four", touche = "nature" }
			local profile = newProfile(stock(selection))
			local ok, reason = CuisineSession.begin(session, profile, selection, false, false, 0)
			expect(ok).to.equal(false)
			expect(reason).to.equal("skill_too_low")
		end)

		it("refuse deux plats à la fois", function()
			local session = CuisineSession.new()
			local profile = newProfile(stock(soup()))
			expect((CuisineSession.begin(session, profile, soup(), false, false, 0))).to.equal(true)
			local ok, reason = CuisineSession.begin(session, profile, soup(), false, false, 1)
			expect(ok).to.equal(false)
			expect(reason).to.equal("already_cooking")
		end)

		it("découvre un plat une seule fois", function()
			local session = CuisineSession.new()
			local profile = newProfile(stock(soup()))
			CuisineSession.begin(session, profile, soup(), false, false, 0)
			local _, _, first = CuisineSession.finish(session, profile, 20, CraftingData, 10)
			for id, count in stock(soup()) do
				profile.materials[id] = count
			end
			CuisineSession.begin(session, profile, soup(), false, false, 30)
			local _, _, second = CuisineSession.finish(session, profile, 50, CraftingData, 10)
			expect(first.new).to.equal(true)
			expect(second.new).to.equal(false)
			expect(first.xp > second.xp).to.equal(true)
		end)

		it("le panier du village sert le plat sans métier, une fois par délai", function()
			local session = CuisineSession.new()
			local profile = newProfile({})
			local ok = CuisineSession.begin(session, profile, soup(), true, true, 0)
			expect(ok).to.equal(true)
			local done, _, finished = CuisineSession.finish(session, profile, 20, CraftingData, 10)
			expect(done).to.equal(true)
			expect(finished.skillXp).to.equal(0)
			local again, reason = CuisineSession.begin(session, profile, soup(), true, true, 60)
			expect(again).to.equal(false)
			expect(reason).to.equal("basket_wait")
			-- Hors du village, le panier n'existe pas.
			local away, awayReason = CuisineSession.begin(
				newProfile and CuisineSession.new(),
				newProfile({}),
				soup(),
				true,
				false,
				0
			)
			expect(away).to.equal(false)
			expect(awayReason).to.equal("missing_ingredients")
		end)

		it("ne laisse pas finir sans avoir commencé", function()
			local ok, reason =
				CuisineSession.finish(CuisineSession.new(), newProfile({}), 10, CraftingData, 10)
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_cooking")
		end)
	end)

	describe("Repas : la soupe à 1, 2, 5 et 8 joueurs", function()
		it("sert chaque convive assis, à 1, 2, 5 et 8 joueurs", function()
			for _, players in { 1, 2, 5, 8 } do
				local _, _, served = mealWith(players, { soup() })
				expect(served ~= nil).to.equal(true)
				expect(#served.served).to.equal(players)
			end
		end)

		it("fait grandir le bonus avec les convives et reste modeste", function()
			local previous = -1
			for _, players in { 1, 2, 5, 8 } do
				local t, events = mealWith(players, { soup() }, false)
				local _ = t
				local started
				for _, event in events do
					if event.kind == "meal" then
						started = event.bonus
					end
				end
				expect(started ~= nil).to.equal(true)
				expect(started.amount >= previous).to.equal(true)
				previous = started.amount
				expect(started.amount <= CuisineData.bonus.maxAmount).to.equal(true)
				expect(started.duration <= CuisineData.bonus.maxDuration).to.equal(true)
			end
			expect(previous > 0).to.equal(true)
		end)

		it("seul, mange avec les villageois et compte pour presque deux", function()
			local _, events = mealWith(1, { soup() }, true)
			local meal
			for _, event in events do
				if event.kind == "meal" then
					meal = event
				end
			end
			expect(#meal.villagers).to.equal(3)
			expect(meal.bonus.guests).to.equal(1 + 3 * CuisineData.villagers.weight)
			local _, aloneEvents = mealWith(1, { soup() }, false)
			for _, event in aloneEvents do
				if event.kind == "meal" then
					expect(#event.villagers).to.equal(0)
					expect(meal.bonus.amount > event.bonus.amount).to.equal(true)
				end
			end
		end)

		it("n'amène pas de villageois quand on est deux ou plus", function()
			local _, events = mealWith(2, { soup() }, true)
			for _, event in events do
				if event.kind == "meal" then
					expect(#event.villagers).to.equal(0)
				end
			end
		end)

		it("récompense les plats différents, pas le même plat posé deux fois", function()
			local other =
				{ base = "poisson", garniture = "fruit", cuisson = "four", touche = "nature" }
			local third =
				{ base = "farine", garniture = "racine", cuisson = "griller", touche = "miel" }
			local function bonusOf(dishes)
				local _, events = mealWith(4, dishes, false)
				for _, event in events do
					if event.kind == "meal" then
						return event.bonus.amount
					end
				end
				return nil
			end
			local one = bonusOf({ soup() })
			local same = bonusOf({ soup(), soup() })
			local two = bonusOf({ soup(), other })
			local three = bonusOf({ soup(), other, third })
			expect(same).to.equal(one)
			expect(two > one).to.equal(true)
			expect(three > two).to.equal(true)
		end)

		it("donne un plat différent aux convives quand il y en a plusieurs", function()
			local other =
				{ base = "poisson", garniture = "fruit", cuisson = "four", touche = "nature" }
			local _, _, served = mealWith(4, { soup(), other }, false)
			local seen = {}
			for _, entry in served.served do
				seen[entry.dish.id] = true
			end
			expect(seen[soup() and "legumes_herbe"]).to.equal(true)
			expect(seen["poisson_fruit"]).to.equal(true)
		end)

		it("refuse le neuvième convive et celui qui arrive pendant le repas", function()
			local t = Repas.new("t", false)
			Repas.place(t, 100, "legumes_herbe", dishOf(soup()), 0)
			for id = 1, 8 do
				expect((Repas.sit(t, id, 0))).to.equal(true)
			end
			local ok, reason = Repas.sit(t, 9, 0)
			expect(ok).to.equal(false)
			expect(reason).to.equal("full")
			-- Table pleine : le repas commence sans attendre la fin du délai.
			Repas.step(t, 1)
			expect(t.phase).to.equal("eating")
			local late, lateReason = Repas.sit(t, 10, 2)
			expect(late).to.equal(false)
			expect(lateReason).to.equal("meal_started")
			local placed, placeReason = Repas.place(t, 10, "x", dishOf(soup()), 2)
			expect(placed).to.equal(false)
			expect(placeReason).to.equal("meal_started")
		end)

		it("refuse un cinquième plat sur la table", function()
			local t = Repas.new("t", false)
			for index = 1, T.maxDishes do
				expect((Repas.place(t, index, "a" .. index, dishOf(soup()), 0))).to.equal(true)
			end
			local ok, reason = Repas.place(t, 9, "z", dishOf(soup()), 0)
			expect(ok).to.equal(false)
			expect(reason).to.equal("table_full_of_dishes")
		end)
	end)

	describe("Repas : déconnexions et mauvaises intentions", function()
		it("continue sans un convive qui se déconnecte pendant l'attente", function()
			local t = Repas.new("t", false)
			Repas.place(t, 100, "legumes_herbe", dishOf(soup()), 0)
			Repas.sit(t, 1, 0)
			Repas.sit(t, 2, 1)
			Repas.leave(t, 1, 2)
			Repas.step(t, T.gatherSeconds + 1)
			local events = Repas.step(t, T.gatherSeconds + T.mealSeconds + 2)
			local served
			for _, event in events do
				if event.kind == "served" then
					served = event.served
				end
			end
			expect(#served).to.equal(1)
			expect(served[1].userId).to.equal(2)
		end)

		it("continue sans un convive qui se déconnecte pendant le repas", function()
			local t = Repas.new("t", false)
			Repas.place(t, 100, "legumes_herbe", dishOf(soup()), 0)
			for id = 1, 3 do
				Repas.sit(t, id, 0)
			end
			Repas.step(t, T.gatherSeconds + 1)
			expect(t.phase).to.equal("eating")
			Repas.leave(t, 2, T.gatherSeconds + 2)
			local events = Repas.step(t, T.gatherSeconds + T.mealSeconds + 2)
			local served
			for _, event in events do
				if event.kind == "served" then
					served = event.served
				end
			end
			expect(#served).to.equal(2)
			expect(t.phase).to.equal("idle")
			expect(#t.seats).to.equal(0)
		end)

		it("libère la table si le dernier convive part avant le repas", function()
			local t = Repas.new("t", false)
			Repas.place(t, 100, "legumes_herbe", dishOf(soup()), 0)
			Repas.sit(t, 1, 0)
			Repas.leave(t, 1, 1)
			expect(t.phase).to.equal("idle")
			-- Le plat reste (il appartient à la table) et un autre peut s'asseoir.
			expect(#t.dishes).to.equal(1)
			expect((Repas.sit(t, 2, 2))).to.equal(true)
			expect(t.phase).to.equal("gathering")
		end)

		it("garde le plat si celui qui l'a posé se déconnecte", function()
			local t = Repas.new("t", false)
			Repas.place(t, 100, "legumes_herbe", dishOf(soup()), 0)
			Repas.sit(t, 1, 0)
			Repas.leave(t, 100, 1)
			Repas.step(t, T.gatherSeconds + 1)
			expect(t.phase).to.equal("eating")
			expect(#t.dishes).to.equal(1)
		end)

		it("ne lève personne d'autre que celui qui part", function()
			local t = Repas.new("t", false)
			Repas.sit(t, 1, 0)
			Repas.sit(t, 2, 0)
			Repas.leave(t, 3, 1)
			expect(#t.seats).to.equal(2)
		end)

		it("ne laisse pas un convive sans plat garder sa place", function()
			local t = Repas.new("t", false)
			Repas.sit(t, 1, 0)
			Repas.step(t, T.seatHoldSeconds + 1)
			expect(#t.seats).to.equal(0)
		end)

		it("fait refroidir un plat jamais servi", function()
			local t = Repas.new("t", false)
			Repas.place(t, 100, "legumes_herbe", dishOf(soup()), 0)
			Repas.step(t, T.dishSeconds + 1)
			expect(#t.dishes).to.equal(0)
		end)

		it("ne laisse manger seul sans attendre que s'il est seul", function()
			local t = Repas.new("t", true)
			Repas.place(t, 100, "legumes_herbe", dishOf(soup()), 0)
			Repas.sit(t, 1, 0)
			Repas.sit(t, 2, 0)
			local ok = Repas.hurry(t, 1, 1)
			expect(ok).to.equal(false)
			Repas.leave(t, 2, 1)
			local alone = Repas.hurry(t, 1, 2)
			expect(alone).to.equal(true)
			expect(t.phase).to.equal("eating")
		end)
	end)

	describe("Repas : un seul bonus à la fois", function()
		it("remplace le repas précédent au lieu de s'y ajouter", function()
			local session = CuisineSession.new()
			local result = dishOf(soup())
			local served = {
				userId = 1,
				dish = { id = result.dish, cook = 1, placedAt = 0, result = result },
				amountBonus = 0.1,
				durationBonus = 0.2,
			}
			CuisineSession.eat(session, served, 0)
			local first = CuisineSession.bonus(session, 1)
			CuisineSession.eat(session, served, 5)
			local second = CuisineSession.bonus(session, 6)
			for stat, amount in first do
				expect(second[stat]).to.equal(amount)
			end
			expect(session.buff.startedAt).to.equal(5)
		end)

		it("finit le bonus à l'heure et le plafonne", function()
			local session = CuisineSession.new()
			local result = dishOf(soup())
			local served = {
				userId = 1,
				dish = { id = result.dish, cook = 1, placedAt = 0, result = result },
				amountBonus = CuisineData.bonus.maxAmount,
				durationBonus = CuisineData.bonus.maxDuration,
			}
			local buff = CuisineSession.eat(session, served, 0)
			for _, entry in buff.stats do
				expect(entry.amount <= CuisineData.statMax).to.equal(true)
			end
			expect(buff.expiresAt <= CuisineData.mealBuffMax).to.equal(true)
			expect(next(CuisineSession.bonus(session, buff.expiresAt + 1))).to.equal(nil)
		end)
	end)

	describe("Cuisine : aucun gain en boucle", function()
		local crafting = Crafting.new(CraftingData, MaterialData, ConsumableData, CraftRecipeData)

		it("acheter, cuisiner puis revendre perd toujours des écus", function()
			for _, selection in allSelections() do
				local spent, back = 0, 0
				for _, need in Cuisine.inputs(selection) do
					spent += math.ceil(crafting.materialValue(need.id) * ShopData.materialMarkup) * need.count
					back += crafting.sellPrice(need.id) * need.count
				end
				expect(back < spent).to.equal(true)
			end
		end)

		it("ne met aucun plat dans le sac : rien à revendre", function()
			local session = CuisineSession.new()
			local profile = newProfile(stock(soup()))
			CuisineSession.begin(session, profile, soup(), false, false, 0)
			CuisineSession.finish(session, profile, 20, CraftingData, 10)
			for id, count in profile.materials do
				expect(count).to.equal(0)
				expect(crafting.sellPrice(id) >= 0).to.equal(true)
			end
			expect(profile.ecus).to.equal(nil)
		end)

		it("plafonne l'expérience de métier de la cuisine par heure", function()
			local session = CuisineSession.new()
			local profile = newProfile({})
			local total = 0
			local now = 0
			for _ = 1, 400 do
				profile.materials = stock(soup())
				now += 20
				session.lastBegin = -1e9
				CuisineSession.begin(session, profile, soup(), false, false, now)
				local ok, _, finished =
					CuisineSession.finish(session, profile, now + 13, CraftingData, 10)
				if ok then
					total += finished.skillXp
				end
				if now >= 3000 then
					break
				end
			end
			local skill = profile.skills.cuisine
			local cap = CraftingData.hourlyCapBase + CraftingData.hourlyCapPerLevel * skill.level
			-- 3 000 s tiennent dans une fenêtre d'une heure : le total reste sous le plafond du niveau final.
			expect(total <= cap).to.equal(true)
		end)

		it("rapporte une heure de cuisine égale à une heure de combat, à 10 % près", function()
			local progression = Progression.new(ProgressionData.xp)
			for _, level in { 10, 30, 60, 100, 150, 200 } do
				local combat = 60 * progression.xpPerMinute(level)
				local cooking = Cuisine.xpPerHour(progression.xpPerMinute(level))
				expect(math.abs(cooking / combat - 1) <= 0.1).to.equal(true)
			end
		end)
	end)
end
