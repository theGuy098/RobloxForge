--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local GatherRegions = Loader.load("data", "GatherRegions")
local GatherRules = Loader.load("logic", "GatherRules")
local MaterialData = Loader.load("data", "MaterialData")
local Peche = Loader.load("logic", "Peche")
local PecheData = Loader.load("data", "PecheData")
local Progression = Loader.load("logic", "Progression")
local ProgressionData = Loader.load("data", "ProgressionData")

-- Pêche du Val d'Aube : 8 à 12 poissons selon l'heure, la météo et l'endroit, un légendaire discret, un combat
-- décidé par le serveur, expérience et revenu dans les cibles de l'équilibrage.
return function()
	local region = PecheData.get("val_d_aube")
	local rules = PecheData.rules
	local progression = Progression.new(ProgressionData.xp)
	local STATES = { "clair", "nuageux", "pluie", "orage", "brouillard" }
	local HABITATS = { "gue", "courant", "fosse", "calme", "profond" }

	local function weightOf(list, id)
		for _, item in list do
			if item.fish.id == id then
				return item.weight
			end
		end
		return 0
	end

	describe("poissons du Val d'Aube", function()
		it("sont 8 à 12, tous au catalogue (source pêche), dont un seul légendaire", function()
			expect(#region.fish >= 8 and #region.fish <= 12).to.equal(true)
			local legendary = 0
			for _, fish in region.fish do
				local material = MaterialData.byId[fish.id]
				expect(material ~= nil).to.equal(true)
				expect(material.source).to.equal("peche")
				expect(material.family).to.equal("poisson")
				expect(fish.strength > 0 and fish.strength <= 1 and fish.fatigue > 0).to.equal(true)
				if fish.legendary then
					legendary += 1
				end
			end
			expect(legendary).to.equal(1)
		end)

		it("dépendent de l'heure, de la météo et de l'endroit de l'eau", function()
			local noon = Peche.weights(region, 12, "clair", "courant")
			local night = Peche.weights(region, 23, "clair", "fosse")
			expect(weightOf(night, "poisson_anguille") > weightOf(noon, "poisson_anguille")).to.equal(
				true
			)
			expect(weightOf(noon, "poisson_perche") > weightOf(night, "poisson_perche")).to.equal(
				true
			)
			local rain = Peche.weights(region, 23, "pluie", "fosse")
			expect(weightOf(rain, "poisson_anguille") > weightOf(night, "poisson_anguille")).to.equal(
				true
			)
			-- La truite aime le courant, pas le fond du lac.
			expect(weightOf(Peche.weights(region, 8, "clair", "courant"), "poisson_truite") > 0).to.equal(
				true
			)
			expect(weightOf(Peche.weights(region, 8, "clair", "profond"), "poisson_truite")).to.equal(
				0
			)
			-- Tous les poissons mordent quelque part.
			local seen = {}
			for hour = 0, 23 do
				for _, weather in STATES do
					for _, habitat in HABITATS do
						for _, item in Peche.weights(region, hour, weather, habitat) do
							seen[item.fish.id] = true
						end
					end
				end
			end
			for _, fish in region.fish do
				expect(seen[fish.id]).to.equal(true)
			end
		end)

		it("cachent le légendaire : l'aube, l'eau profonde, jamais l'orage, très rare", function()
			local id = "poisson_esturgeon"
			expect(weightOf(Peche.weights(region, 12, "brouillard", "fosse"), id)).to.equal(0)
			expect(weightOf(Peche.weights(region, 6, "clair", "gue"), id)).to.equal(0)
			expect(weightOf(Peche.weights(region, 6, "orage", "fosse"), id)).to.equal(0)
			local best = Peche.weights(region, 6, "brouillard", "fosse")
			local total = 0
			for _, item in best do
				total += item.weight
			end
			local share = weightOf(best, id) / total
			expect(share > 0 and share < 0.05).to.equal(true)
			-- Sur une journée ordinaire, moins d'une prise sur 500.
			local sum, legendary = 0, 0
			for hour = 0, 23 do
				for _, habitat in HABITATS do
					for _, item in Peche.weights(region, hour, "clair", habitat) do
						sum += item.weight
						if item.fish.legendary then
							legendary += item.weight
						end
					end
				end
			end
			expect(legendary / sum < 0.002).to.equal(true)
		end)

		it("choisissent de façon pondérée", function()
			local list = Peche.weights(region, 12, "clair", "gue")
			expect(Peche.pick(list, 0) ~= nil).to.equal(true)
			expect(Peche.pick(list, 0.999999) ~= nil).to.equal(true)
			expect(Peche.pick({}, 0.5)).to.equal(nil)
		end)

		it("pèsent moins au même endroit après plusieurs lancers", function()
			local state = Peche.newState()
			for i = 1, 3 do
				table.insert(state.history, { 100 + i, 50, 50 })
			end
			expect(Peche.recent(rules, state, 120, 52, 51)).to.equal(3)
			expect(Peche.recent(rules, state, 120, 90, 90)).to.equal(0)
			expect(Peche.recent(rules, state, 100 + rules.spotMemory + 10, 52, 51)).to.equal(0)
			expect(Peche.waitSeconds(rules, 0.5, 3) > Peche.waitSeconds(rules, 0.5, 0)).to.equal(
				true
			)
		end)
	end)

	local fishOf = function(id)
		for _, fish in region.fish do
			if fish.id == id then
				return fish
			end
		end
		error("poisson inconnu")
	end
	local function cast(state, now, overrides)
		local req = {
			now = now,
			alive = true,
			player = { x = 0, y = 70, z = 0 },
			landing = { x = 12, z = 0 },
			fish = fishOf("poisson_gardon"),
			roll = 0,
			easy = false,
			seed = "essai",
		}
		for key, value in overrides or {} do
			req[key] = value
		end
		return Peche.cast(rules, state, req)
	end

	describe("lancer, touche, ferrage", function()
		it("refuse un lancer mort, trop loin, trop vite, trop souvent, ou sans poisson", function()
			local state = Peche.newState()
			local ok, why = cast(state, 10, { alive = false })
			expect(why).to.equal("mort")
			ok, why = cast(state, 10, { landing = { x = 80, z = 0 } })
			expect(why).to.equal("loin")
			ok, why = cast(state, 10, { fish = false })
			expect(ok).to.equal(false)
			ok = cast(state, 10)
			expect(ok).to.equal(true)
			ok, why = cast(state, 10.1)
			expect(why).to.equal("occupe")
			Peche.cancel(state)
			ok, why = cast(state, 10.5)
			expect(why).to.equal("trop_vite")
			local single, refused = Peche.newState(), 0
			for i = 1, 60 do
				Peche.cancel(single)
				if not cast(single, 100 + i * 1.3) then
					refused += 1
				end
			end
			expect(refused > 0).to.equal(true)
		end)

		it("attend la touche fixée par le serveur, puis laisse une fenêtre de ferrage", function()
			local state = Peche.newState()
			cast(state, 10)
			expect(state.biteAt >= 10 + rules.waitMin).to.equal(true)
			expect(Peche.update(rules, state, 10.5)).to.equal(nil)
			expect(Peche.update(rules, state, state.biteAt + 0.01)).to.equal("touche")
			expect(Peche.update(rules, state, state.biteAt + rules.biteWindow + 0.1)).to.equal(
				"echappee"
			)
			expect(state.phase).to.equal("idle")
		end)

		it("perd le poisson ferré avant la touche ou plus vite qu'un réflexe humain", function()
			local state = Peche.newState()
			cast(state, 10)
			local ok, why = Peche.strike(rules, state, 11)
			expect(ok).to.equal(false)
			expect(why).to.equal("trop_tot")
			expect(state.phase).to.equal("idle")
			cast(state, 20)
			Peche.update(rules, state, state.biteAt + 0.001)
			ok, why = Peche.strike(rules, state, state.biteAt + 0.05)
			expect(why).to.equal("trop_tot")
			cast(state, 40)
			Peche.update(rules, state, state.biteAt + 0.001)
			ok = Peche.strike(rules, state, state.biteAt + 0.4)
			expect(ok).to.equal(true)
			expect(state.phase).to.equal("fight")
		end)

		it("élargit la fenêtre de ferrage en version simple", function()
			local state = Peche.newState()
			cast(state, 10, { easy = true })
			Peche.update(rules, state, state.biteAt + 0.001)
			expect(Peche.update(rules, state, state.biteAt + 2)).to.equal(nil)
			expect(Peche.strike(rules, state, state.biteAt + 2)).to.equal(true)
		end)
	end)

	-- Joue un combat avec une stratégie, au pas de 0,1 s. Renvoie le résultat et la durée.
	local function fight(id, easy, strategy)
		local state = Peche.newState()
		cast(state, 0, { fish = fishOf(id), easy = easy })
		Peche.update(rules, state, state.biteAt + 0.001)
		Peche.strike(rules, state, state.biteAt + 0.3)
		local now = state.biteAt + 0.3
		local result = "combat"
		local holding = false
		while result == "combat" and now - state.fightStart < 200 do
			now += 0.1
			holding = strategy(state, holding)
			Peche.setReeling(state, holding)
			result = Peche.step(rules, state, now)
		end
		return result, now - state.fightStart, state
	end

	-- Joueur correct : tire jusqu'à 0,75 de tension, lâche jusqu'à 0,35.
	local function careful(state, holding)
		if holding and state.tension > 0.75 then
			return false
		elseif not holding and state.tension < 0.35 then
			return true
		end
		return holding
	end

	describe("combat", function()
		it("fatigue chaque poisson pour un joueur attentif, sans casse", function()
			for _, fish in region.fish do
				local result, seconds = fight(fish.id, false, careful)
				if result ~= "prise" then
					error(`{fish.id} : {result} après {seconds} s`)
				end
				expect(seconds < 90).to.equal(true)
			end
		end)

		it(
			"casse la ligne de qui tire sans relâche, et perd le poisson de qui ne tire pas",
			function()
				local always = function()
					return true
				end
				local never = function()
					return false
				end
				expect((fight("poisson_silure", false, always))).to.equal("casse")
				expect((fight("poisson_carpe", false, never))).to.equal("echappe")
			end
		)

		it("ne casse jamais en version simple et se gagne en tenant appuyé", function()
			for _, fish in region.fish do
				local result = fight(fish.id, true, function()
					return true
				end)
				expect(result).to.equal("prise")
			end
		end)

		it("ne laisse pas le client faire avancer le temps d'un coup", function()
			local state = Peche.newState()
			cast(state, 0, { fish = fishOf("poisson_gardon") })
			Peche.update(rules, state, state.biteAt + 0.001)
			Peche.strike(rules, state, state.biteAt + 0.3)
			Peche.setReeling(state, true)
			local before = state.lastStep
			-- Un seul grand saut : la simulation avance par petits pas bornés, le résultat reste celui du combat.
			local result = Peche.step(rules, state, before + 1)
			expect(result == "combat" or result == "casse").to.equal(true)
			expect(state.lastStep <= before + 1 + 1e-9).to.equal(true)
		end)

		it("donne une belle prise au combat mené en zone sûre", function()
			local result, _, state = fight("poisson_perche", false, careful)
			expect(result).to.equal("prise")
			local caught = Peche.landed(rules, state)
			expect(caught.goodShare > 0).to.equal(true)
			expect(state.phase).to.equal("idle")
			local _, _, legendary = fight("poisson_esturgeon", false, careful)
			expect(Peche.landed(rules, legendary).big).to.equal(false)
		end)
	end)

	describe("expérience et revenu (cibles)", function()
		it(
			"donnent à une heure de pêche l'expérience d'une heure de combat, à 10 % près, plafond compris",
			function()
				if game ~= nil then
					return
				end
				local _, perHour = Peche.pace(rules, region, 0.6)
				expect(perHour > 30 and perHour < 140).to.equal(true)
				for _, level in { 5, 10, 15, 20 } do
					local ledger, total, count = GatherRules.newLedger(), 0, math.floor(perHour)
					for i = 1, count do
						total += GatherRules.xp(
							progression,
							GatherRegions.rules,
							ledger,
							i * 3600 / count,
							level,
							level,
							rules.xpMinutesPerCatch
						)
					end
					local combat = ProgressionData.xp.monstersPerMinute
						* 60
						* progression.xpPerMonster(level)
					local ratio = total / combat
					if math.abs(ratio - 1) > 0.1 then
						error(
							`niveau {level} : pêche {total} contre combat {combat} ({ratio}, {perHour} prises/h)`
						)
					end
					-- Un pêcheur deux fois plus rapide n'obtient pas plus que le plafond.
					local fast = GatherRules.newLedger()
					local fastTotal = 0
					for i = 1, math.floor(perHour * 2) do
						fastTotal += GatherRules.xp(
							progression,
							GatherRegions.rules,
							fast,
							i * 1800 / count,
							level,
							level,
							rules.xpMinutesPerCatch
						)
					end
					expect(fastTotal <= combat * 1.1 + progression.xpPerMinute(level)).to.equal(
						true
					)
				end
			end
		)

		it(
			"rapportent, vendues aux PNJ, entre 60 % et 110 % du revenu horaire cible du niveau 10",
			function()
				if game ~= nil then
					return
				end
				local fs = (require :: any)("@lune/fs")
				local serde = (require :: any)("@lune/serde")
				local p = serde.decode("json", fs.readFile("simulations/params.json"))
				local _, perHour = Peche.pace(rules, region, 0.6)
				-- Valeur moyenne d'une prise, sur 24 heures, les cinq temps (poids de la région) et les cinq habitats.
				local value, total = 0, 0
				for hour = 0, 23 do
					for _, habitat in HABITATS do
						for _, item in Peche.weights(region, hour, "clair", habitat) do
							value += item.weight * MaterialData.byId[item.fish.id].value
							total += item.weight
						end
					end
				end
				local average = value / total
				-- 1 prise, et 2 pour les belles prises (supposées sur un tiers des combats).
				local income = perHour * (1 + 1 / 3) * average * p.artisanat.ratio_vente_pnj
				local target = p.prix_reference.revenu_horaire_cible["10"]
				local ratio = income / target
				if ratio < 0.6 or ratio > 1.1 then
					error(
						`revenu de pêche {income} pour une cible de {target} ({ratio}, {perHour} prises/h, {average} écus)`
					)
				end
			end
		)
	end)
end
