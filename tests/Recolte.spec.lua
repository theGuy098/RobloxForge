--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Carte = Loader.load("data", "carte")
local CarteRelief = Loader.load("logic", "CarteRelief")
local GatherRegions = Loader.load("data", "GatherRegions")
local GatherRules = Loader.load("logic", "GatherRules")
local GatherSpots = Loader.load("logic", "GatherSpots")
local MaterialData = Loader.load("data", "MaterialData")
local Progression = Loader.load("logic", "Progression")
local ProgressionData = Loader.load("data", "ProgressionData")
local Locale = Loader.load("logic", "Locale")
local PecheData = Loader.load("data", "PecheData")
local Region = Loader.load("logic", "Region")
local Textes = Loader.load("data", "textes/Recolte")

-- Récolte du Val d'Aube : positions valides sur 500 graines, expérience et revenu dans les cibles, aucune
-- récompense sans contrôle de distance et de délai. Les cibles viennent de simulations/params.json.
local SEEDS = 500
local SOURCES =
	{ arbre = "coupe", minerai = "mine", herbe = "cueillette", champignon = "cueillette" }
local FAMILIES = {
	arbre = { bois = true, bois_enchante = true },
	verger = { fruit = true },
	herbe = { herbe = true, fleur = true },
	champignon = { champignon = true },
	champ = { cereale = true, fibre = true, legume = true },
	berge = { fibre = true, herbe = true },
	minerai = { minerai = true, pierre = true, gemme = true },
}

return function()
	local reader = CarteRelief.new(Carte)
	local region = GatherRegions.get("val_d_aube")
	local rules = GatherRegions.rules
	local progression = Progression.new(ProgressionData.xp)

	local function context(seed)
		return { reader = reader, region = region, regionAt = Region.regionAt, seed = seed }
	end

	-- Cases tirées d'après la graine, autour du village et jusqu'à 3 000 studs.
	local function nodesOfSeed(n)
		local ctx = context(`graine{n}`)
		local pick = (n * 7919) % 6000 - 3000
		local list = {}
		for dx = 0, 2 do
			for dz = 0, 2 do
				local cx = math.floor((region.center[1] + pick) / region.cell) + dx
				local cz = math.floor((region.center[2] + (pick * 3) % 5000 - 2500) / region.cell)
					+ dz
				for _, node in GatherSpots.cell(ctx, cx, cz) do
					table.insert(list, node)
				end
			end
		end
		return list
	end

	describe("gisements du Val d'Aube", function()
		it("sont tous valides sur 500 graines", function()
			local total, kinds = 0, {}
			for n = 1, SEEDS do
				for _, node in nodesOfSeed(n) do
					total += 1
					kinds[node.kind] = (kinds[node.kind] or 0) + 1
					local cfg = region.kinds[node.kind]
					local h, water, _, slope, shore, roadAxis, roadHalf =
						reader.sample(node.x, node.z)
					expect(water).to.equal(nil)
					expect(math.abs(h - node.y) < 1e-6).to.equal(true)
					expect(Region.regionAt(node.x, node.z)).to.equal(region.region)
					expect(shore >= region.waterMargin).to.equal(true)
					expect(roadAxis - roadHalf >= region.roadMargin).to.equal(true)
					expect(
						GatherSpots.fits(cfg, node.biome, slope, math.min(shore, GatherSpots.FAR))
					).to.equal(true)
					expect(node.level >= region.levels[1] and node.level <= region.levels[2]).to.equal(
						true
					)
					expect(node.x == node.x and node.z == node.z and node.y == node.y).to.equal(
						true
					)
					for _, zone in region.keepOut do
						local dx, dz = node.x - zone[1], node.z - zone[2]
						expect(dx * dx + dz * dz >= zone[3] * zone[3]).to.equal(true)
					end
				end
			end
			expect(total > 500).to.equal(true)
			for _, kind in region.order do
				expect(kinds[kind] ~= nil).to.equal(true)
			end
		end)

		it("ne posent rien dans les rues de Brèchemoulin ni d'Auréval", function()
			for _, ville in { { -2950, 5050, 600 }, { -1000, -1000, 4000 } } do
				local ecartee = false
				for _, zone in region.keepOut do
					ecartee = ecartee
						or (zone[1] == ville[1] and zone[2] == ville[2] and zone[3] >= ville[3])
				end
				expect(ecartee).to.equal(true)
			end
		end)

		it("sont les mêmes pour la même graine et différents pour une autre", function()
			local a, b, c = nodesOfSeed(7), nodesOfSeed(7), nodesOfSeed(8)
			expect(#a).to.equal(#b)
			for i = 1, #a do
				expect(a[i].id).to.equal(b[i].id)
				expect(a[i].x).to.equal(b[i].x)
			end
			local same = #a == #c
			if same then
				for i = 1, #a do
					same = same and a[i].x == c[i].x
				end
			end
			expect(same).to.equal(false)
		end)

		it(
			"ne donnent que des matériaux du catalogue, de la bonne famille et de bas niveau",
			function()
				for kind, cfg in region.kinds do
					expect(#cfg.pool >= 2).to.equal(true)
					for _, item in cfg.pool do
						local material = MaterialData.byId[item.id]
						if material == nil then
							error(`matériau absent du catalogue : {item.id}`)
						end
						expect(FAMILIES[kind][material.family]).to.equal(true)
						expect(material.level <= 3).to.equal(true)
						expect(item.weight > 0).to.equal(true)
						if SOURCES[kind] then
							expect(material.source).to.equal(SOURCES[kind])
						end
						if material.level >= 2 then
							expect((item.minLevel or 1) >= 6).to.equal(true)
						end
					end
				end
			end
		)

		it("changent avec l'heure : fleur lunaire la nuit, rosée plus riche à l'aube", function()
			local herbe = region.kinds.herbe
			local function has(pool, id)
				for _, item in pool do
					if item.id == id then
						return true
					end
				end
				return false
			end
			expect(
				has(
					GatherSpots.pool(herbe, rules, 23, 10, "prairie_vallonnee", false),
					"fleur_fleur_lunaire"
				)
			).to.equal(true)
			expect(
				has(
					GatherSpots.pool(herbe, rules, 12, 10, "prairie_vallonnee", false),
					"fleur_fleur_lunaire"
				)
			).to.equal(false)
			expect(GatherSpots.stock(herbe, 6)).to.equal(herbe.stock + 1)
			expect(GatherSpots.stock(herbe, 14)).to.equal(herbe.stock)
			-- Niveau 1 : aucun matériau de niveau 2.
			expect(
				has(
					GatherSpots.pool(region.kinds.champ, rules, 12, 1, "bocage_agricole", false),
					"cereale_avoine"
				)
			).to.equal(false)
		end)

		it("favorisent les rares avec un geste fin", function()
			local pool =
				GatherSpots.pool(region.kinds.minerai, rules, 12, 10, "lande_bruyere", false)
			local fine =
				GatherSpots.pool(region.kinds.minerai, rules, 12, 10, "lande_bruyere", true)
			local function share(list, id)
				local total, mine = 0, 0
				for _, item in list do
					total += item.weight
					if item.id == id then
						mine = item.weight
					end
				end
				return mine / total
			end
			expect(share(fine, "pierre_bloc_de_marbre") > share(pool, "pierre_bloc_de_marbre")).to.equal(
				true
			)
		end)
	end)

	-- Un joueur et un gisement face à face, sur le sol.
	local node = { x = 0, y = 70, z = 0 }
	local function begin(ledger, now, overrides)
		local req = {
			now = now,
			alive = true,
			player = { x = 3, y = 70, z = 0 },
			node = node,
			nodeReadyAt = 0,
			nodeId = "arbre:1:1",
			kind = "arbre",
			gesture = region.kinds.arbre.gesture,
			roll = 0.5,
			easy = false,
		}
		for key, value in overrides or {} do
			req[key] = value
		end
		return GatherRules.begin(rules, ledger, req)
	end
	local function finish(ledger, session, now, overrides)
		local req = {
			now = now,
			alive = true,
			player = { x = 3, y = 70, z = 0 },
			node = node,
			token = session.token,
		}
		for key, value in overrides or {} do
			req[key] = value
		end
		return GatherRules.finish(rules, ledger, req)
	end

	describe("règles du geste (distance et délai)", function()
		it(
			"refuse un début de geste trop loin, mort, trop haut, ou sur un gisement vide",
			function()
				local ledger = GatherRules.newLedger()
				local session, why = begin(ledger, 10, { player = { x = 60, y = 70, z = 0 } })
				expect(session).to.equal(nil)
				expect(why).to.equal("loin")
				_, why = begin(ledger, 10, { player = { x = 3, y = 120, z = 0 } })
				expect(why).to.equal("loin")
				_, why = begin(ledger, 10, { alive = false })
				expect(why).to.equal("mort")
				_, why = begin(ledger, 10, { nodeReadyAt = 99 })
				expect(why).to.equal("pas_pret")
				session = begin(ledger, 10)
				expect(session ~= nil).to.equal(true)
			end
		)

		it("refuse deux débuts trop rapprochés et plus de 30 par minute", function()
			local ledger = GatherRules.newLedger()
			expect(begin(ledger, 10) ~= nil).to.equal(true)
			local _, why = begin(ledger, 10.2)
			expect(why).to.equal("trop_vite")
			local granted = 0
			for i = 1, 100 do
				if begin(GatherRules.newLedger(), i) ~= nil then
					granted += 1
				end
			end
			expect(granted).to.equal(100) -- chaque joueur a son propre registre
			local single, refused = GatherRules.newLedger(), 0
			for i = 1, 80 do
				local s = begin(single, 100 + i * 0.9)
				if s == nil then
					refused += 1
				end
			end
			expect(refused > 0).to.equal(true)
		end)

		it(
			"ne paie rien avant le délai minimal, après la grâce, avec un mauvais jeton, ou de loin",
			function()
				local ledger = GatherRules.newLedger()
				local session = begin(ledger, 10)
				local outcome, why = finish(ledger, session, 10.1)
				expect(outcome).to.equal(nil)
				expect(why).to.equal("trop_tot")
				session = begin(ledger, 20)
				outcome, why = finish(ledger, session, 20 + session.duration + rules.grace + 0.1)
				expect(why).to.equal("trop_tard")
				session = begin(ledger, 30)
				outcome, why = GatherRules.finish(rules, ledger, {
					now = 31.5,
					alive = true,
					player = { x = 3, y = 70, z = 0 },
					node = node,
					token = 999,
				})
				expect(outcome).to.equal(nil)
				expect(why).to.equal("jeton")
				session = begin(ledger, 40)
				outcome, why = finish(ledger, session, 41.5, { player = { x = 90, y = 70, z = 0 } })
				expect(why).to.equal("loin")
				session = begin(ledger, 50)
				outcome, why = finish(ledger, session, 51.5, { alive = false })
				expect(why).to.equal("mort")
			end
		)

		it("consomme la session : une même fin ne paie qu'une fois", function()
			local ledger = GatherRules.newLedger()
			local session = begin(ledger, 10)
			local outcome = finish(ledger, session, 10 + session.duration * session.sweet)
			expect(outcome ~= nil).to.equal(true)
			local again, why = finish(ledger, session, 12)
			expect(again).to.equal(nil)
			expect(why).to.equal("pas_de_geste")
		end)

		it("donne la qualité par le soin du geste, pas par le hasard", function()
			local function tierAt(fraction, easy)
				local ledger = GatherRules.newLedger()
				local session = begin(ledger, 10, { easy = easy })
				local outcome = finish(
					ledger,
					session,
					10 + session.duration * (session.sweet + fraction * session.width)
				)
				return outcome and outcome.tier
			end
			expect(tierAt(0, false)).to.equal(2)
			expect(tierAt(0.7, false)).to.equal(1)
			expect(tierAt(1.6, false)).to.equal(0)
			expect(tierAt(-1.1, false)).to.equal(0)
			-- Version simple : toujours « soigné », même sans viser.
			expect(tierAt(1.6, true)).to.equal(1)
			-- Même geste, même qualité : aucun tirage.
			expect(tierAt(0.3, false)).to.equal(tierAt(0.3, false))
		end)
	end)

	describe("partage d'un gisement", function()
		it("ne donne jamais plus que le stock ni plus que la part équitable", function()
			for stock = 1, 6 do
				for wantedA = 1, 2 do
					for wantedB = 1, 2 do
						for first = 1, 2 do
							local remaining, got = stock, { 0, 0 }
							local order = if first == 1 then { 1, 2 } else { 2, 1 }
							local wanted = { wantedA, wantedB }
							for position, who in order do
								local others = 2 - position
								local n = GatherRules.take(remaining, wanted[who], others)
								expect(n <= wanted[who]).to.equal(true)
								remaining -= n
								got[who] += n
							end
							expect(remaining >= 0).to.equal(true)
							expect(got[1] + got[2] <= stock).to.equal(true)
							expect(math.abs(got[1] - got[2]) <= 1).to.equal(true)
						end
					end
				end
			end
			expect(GatherRules.take(4, 2, 0)).to.equal(2)
			expect(GatherRules.take(0, 2, 0)).to.equal(0)
		end)
	end)

	describe("plafonds anti-abus", function()
		it("plafonnent les unités sur une heure glissante", function()
			local ledger, total = GatherRules.newLedger(), 0
			for i = 1, 400 do
				total += GatherRules.capUnits(rules, ledger, i * 5, 2)
			end
			-- 400 gestes en 2 000 s : au plus le plafond horaire.
			expect(total <= rules.unitsPerHour).to.equal(true)
			expect(GatherRules.capUnits(rules, ledger, 2000 + 3700, 2)).to.equal(2)
		end)

		it("plafonnent l'expérience à une heure de combat plus 10 %", function()
			for _, level in { 5, 10, 15, 20 } do
				local ledger, total = GatherRules.newLedger(), 0
				for i = 1, 600 do
					total += GatherRules.xp(
						progression,
						rules,
						ledger,
						i * 5,
						level,
						level,
						GatherRegions.xpMinutesPerGesture
					)
				end
				local combatHour = 60 * progression.xpPerMinute(level)
				expect(total <= combatHour * 1.1 + progression.xpPerMinute(level)).to.equal(true)
				expect(total > 0).to.equal(true)
			end
		end)
	end)

	describe("expérience et revenu (cibles)", function()
		local params
		local function load()
			if params == nil then
				local fs = (require :: any)("@lune/fs")
				local serde = (require :: any)("@lune/serde")
				params = serde.decode("json", fs.readFile("simulations/params.json"))
			end
			return params
		end

		it("garde les chiffres de params.json (ligne recolte)", function()
			if game ~= nil then
				return
			end
			local line = load().activites.lignes.recolte
			expect(GatherRegions.xpMinutesPerGesture).to.equal(line.xp_par_geste)
			expect(rules.unitsPerHour).to.equal(math.floor(line.ressource_par_heure * 1.1 + 0.5))
			expect(rules.xpMinutesPerHour).to.equal(66)
		end)

		it(
			"donne à une heure de récolte l'expérience d'une heure de combat, à 10 % près",
			function()
				if game ~= nil then
					return
				end
				local line = load().activites.lignes.recolte
				local gestures = math.min(
					line.cadence_par_heure * line.part_active,
					line.ressource_par_heure / line.ressource_par_geste
				)
				for _, level in { 5, 10, 15, 20 } do
					local ledger, total = GatherRules.newLedger(), 0
					local step = 3600 / gestures
					for i = 1, math.floor(gestures) do
						total += GatherRules.xp(
							progression,
							rules,
							ledger,
							i * step,
							level,
							level,
							GatherRegions.xpMinutesPerGesture
						)
					end
					local combat = ProgressionData.xp.monstersPerMinute
						* 60
						* progression.xpPerMonster(level)
					local ratio = total / combat
					if math.abs(ratio - 1) > 0.1 then
						error(`niveau {level} : récolte {total} contre combat {combat} ({ratio})`)
					end
				end
			end
		)

		it(
			"rapporte, vendue aux PNJ, entre 60 % et 110 % du revenu horaire cible du niveau 10",
			function()
				if game ~= nil then
					return
				end
				local p = load()
				local line = p.activites.lignes.recolte
				local gestures = line.cadence_par_heure * line.part_active
				-- Fréquence de chaque sorte, mesurée sur les 500 graines.
				local kinds, count = {}, 0
				for n = 1, SEEDS do
					for _, item in nodesOfSeed(n) do
						kinds[item.kind] = (kinds[item.kind] or 0) + 1
						count += 1
					end
				end
				local perUnit = 0
				for kind, found in kinds do
					local valueSum = 0
					for hour = 0, 23 do
						local pool = GatherSpots.pool(
							region.kinds[kind],
							rules,
							hour,
							10,
							"prairie_vallonnee",
							false
						)
						local weight, value = 0, 0
						for _, item in pool do
							weight += item.weight
							value += item.weight * MaterialData.byId[item.id].value
						end
						valueSum += value / weight
					end
					perUnit += found / count * valueSum / 24
				end
				-- Qualités supposées : 25 % brut, 50 % soigné, 25 % fin.
				local units = 0.25 * rules.units[1] + 0.5 * rules.units[2] + 0.25 * rules.units[3]
				local income = gestures * units * perUnit * p.artisanat.ratio_vente_pnj
				local target = p.prix_reference.revenu_horaire_cible["10"]
				local ratio = income / target
				if ratio < 0.6 or ratio > 1.1 then
					error(`revenu de récolte {income} pour une cible de {target} ({ratio})`)
				end
				-- Le plafond d'unités reste au-dessus du rythme normal.
				expect(gestures * units <= rules.unitsPerHour).to.equal(true)
			end
		)
	end)

	describe("textes de la récolte et de la pêche", function()
		it("existent en français et en anglais avec les mêmes arguments", function()
			local count = 0
			for key, fr in Textes.fr do
				local en = Textes.en[key]
				if en == nil then
					error("clé absente en anglais : " .. key)
				end
				expect(Locale.sameSpecifiers(fr, en)).to.equal(true)
				count += 1
			end
			for key in Textes.en do
				expect(Textes.fr[key] ~= nil).to.equal(true)
			end
			expect(count > 40).to.equal(true)
		end)

		it("nomment chaque gisement, chaque outil et chaque poisson", function()
			for kind, cfg in region.kinds do
				expect(Textes.fr["recolte_objet_" .. kind] ~= nil).to.equal(true)
				expect(Textes.fr["recolte_action_" .. kind] ~= nil).to.equal(true)
				if cfg.tool ~= "canne" then
					expect(Textes.fr["recolte_outil_" .. cfg.tool] ~= nil).to.equal(true)
				end
			end
			for _, fish in PecheData.get("val_d_aube").fish do
				expect(Textes.fr["peche_nom_" .. fish.id] ~= nil).to.equal(true)
				expect(Textes.en["peche_nom_" .. fish.id] ~= nil).to.equal(true)
			end
		end)
	end)
end
