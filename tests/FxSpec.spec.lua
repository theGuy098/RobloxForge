--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local FxSpec = Loader.load("data", "combat/FxSpec")
local FxData = Loader.load("data", "combat/FxData")
local Categories = Loader.load("data", "combat/Categories")
local Bricks = Loader.load("data", "combat/Bricks")
local SfxCustom = Loader.load("data", "SfxCustom")

local function signature(phase)
	local parts = { tostring(phase.arc) }
	for _, layer in phase.layers do
		local keys = {}
		for key in layer do
			table.insert(keys, key)
		end
		table.sort(keys)
		local text = {}
		for _, key in keys do
			table.insert(text, key .. "=" .. tostring(layer[key]))
		end
		table.insert(parts, table.concat(text, ","))
	end
	return table.concat(parts, "|")
end

local MIN_LAYERS = { swing = 3, hit = 4, cast = 3, release = 4, impact = 6 }
local SCREEN = { shake = true, hitstop = true, fov = true, tint = true, vignette = true }

-- Clés et phases attendues pour une catégorie.
local function expected(categoryId)
	local category = Categories.byId[categoryId]
	local list = {}
	for index = 1, #category.moveset.combo do
		table.insert(list, { key = `m1_{index}`, phases = { "swing", "hit" } })
	end
	for _, brick in Bricks.families[category.moveset.family] do
		table.insert(list, { key = brick, phases = { "cast", "release", "impact" } })
	end
	for _, key in { "slot_r", "slot_f", "slot_g" } do
		table.insert(list, { key = key, phases = { "cast", "impact" } })
	end
	return list
end

-- Les touches ont une signature plus riche que les briques (G : la plus spectaculaire).
local SLOT_MIN = {
	slot_r = { cast = 4, impact = 7 },
	slot_f = { cast = 4, impact = 7 },
	slot_g = { cast = 6, impact = 10 },
}

return function()
	describe("FxSpec : vocabulaire", function()
		it("refuse un effet inconnu, un ancrage inconnu et une valeur hors bornes", function()
			expect(#FxSpec.check({ t = 0, fx = "n_importe_quoi" })).to.equal(1)
			expect(#FxSpec.check({ t = 0, fx = "flash", at = "ciel" })).to.equal(1)
			expect(#FxSpec.check({ t = 0, fx = "flash", size = 999 })).to.equal(1)
			expect(#FxSpec.check({ t = 2, fx = "flash" })).to.equal(1)
			expect(#FxSpec.check({ t = 0.1, fx = "flash", size = 5, c = "primary", at = "tip" })).to.equal(
				0
			)
		end)

		it("donne un défaut à chaque paramètre et borne les valeurs", function()
			local layer = { t = 0, fx = "ring", radius = 12 }
			expect(FxSpec.value(layer, "radius")).to.equal(12)
			expect(FxSpec.value(layer, "life")).to.equal(0.4)
			expect(FxSpec.value({ t = 0, fx = "ring", radius = 500 }, "radius")).to.equal(36)
		end)
	end)

	for _, categoryId in Categories.order do
		describe("FxData : " .. categoryId, function()
			local set = FxData.get(categoryId)

			it("existe", function()
				expect(set).to.be.ok()
			end)

			it("a une mise en scène valide pour chaque phase déclarée", function()
				for key, move in set do
					for phaseName, phase in move do
						local errors = FxSpec.checkPhase(phase)
						if #errors > 0 then
							error(`{categoryId}.{key}.{phaseName} : {errors[1]}`)
						end
					end
				end
			end)

			it("couvre chaque coup d'enchaînement et chaque brique", function()
				for _, entry in expected(categoryId) do
					local move = set[entry.key]
					if not move then
						error(`{categoryId} : mise en scène manquante pour « {entry.key} »`)
					end
					for _, phase in entry.phases do
						if not move[phase] then
							error(`{categoryId}.{entry.key} : phase « {phase} » manquante`)
						end
						local layers = move[phase].layers
						local minimum = if SLOT_MIN[entry.key]
							then SLOT_MIN[entry.key][phase]
							else MIN_LAYERS[phase]
						if #layers < minimum then
							error(
								`{categoryId}.{entry.key}.{phase} : {#layers} couches, il en faut au moins {minimum}`
							)
						end
						local screens = 0
						local white = false
						local tinted = false
						for _, layer in layers do
							if SCREEN[layer.fx] then
								screens += 1
							end
							if layer.c == "white" or layer.c2 == "white" or layer.fx == "flash" then
								white = true
							end
							if
								layer.c == "primary"
								or layer.c == "secondary"
								or layer.c == "dark"
							then
								tinted = true
							end
						end
						if screens > 3 then
							error(
								`{categoryId}.{entry.key}.{phase} : {screens} effets d'écran (max 3)`
							)
						end
						if
							(phase == "hit" or phase == "impact" or phase == "release")
							and not (white and tinted)
						then
							error(
								`{categoryId}.{entry.key}.{phase} : il faut un cœur blanc ET une teinte (3 tons)`
							)
						end
					end
				end
			end)

			it("a un son synthétisé pour chaque phase", function()
				for _, entry in expected(categoryId) do
					for _, phase in entry.phases do
						local name = `{categoryId}.{entry.key}.{phase}`
						if not SfxCustom.catalog[name] then
							error(`son manquant : {name}`)
						end
					end
				end
			end)

			it("ne répète pas deux fois la même mise en scène", function()
				local seen = {}
				for key, move in set do
					for phaseName, phase in move do
						local text = signature(phase)
						local other = seen[text]
						if other then
							error(`{categoryId}.{key}.{phaseName} copie {other}`)
						end
						seen[text] = `{key}.{phaseName}`
					end
				end
			end)
		end)
	end

	describe("FxData : entre catégories", function()
		it("distingue la même brique d'une catégorie à l'autre", function()
			for _, family in { "melee" } do
				local seen = {}
				for _, categoryId in Categories.order do
					local category = Categories.byId[categoryId]
					if category.moveset.family == family then
						for _, brick in Bricks.families[family] do
							local move = FxData.get(categoryId)[brick]
							if move and move.release then
								local text = brick .. ":" .. signature(move.release)
								if seen[text] then
									error(`{categoryId}.{brick} copie {seen[text]}`)
								end
								seen[text] = categoryId
							end
						end
					end
				end
			end
		end)
	end)

	describe("FxData : compétences de classe", function()
		local set = FxData.get("classes")
		local SkillVfx = Loader.load("data", "SkillVfx")
		local families = {}
		for _, skill in SkillVfx do
			if skill.motif then
				families[skill.motif.family] = true
			end
		end

		it("couvre chaque famille de motif, normale et lourde, en cast et impact", function()
			for family in families do
				for _, key in { family, family .. "_big" } do
					local move = set[key]
					if not move then
						error(`classes : mise en scène manquante pour « {key} »`)
					end
					local heavy = string.sub(key, -4) == "_big"
					local needs = { cast = if heavy then 5 else 4, impact = if heavy then 9 else 7 }
					for phase, minimum in needs do
						local entry = move[phase]
						if not entry then
							error(`classes.{key} : phase « {phase} » manquante`)
						end
						local errors = FxSpec.checkPhase(entry)
						if #errors > 0 then
							error(`classes.{key}.{phase} : {errors[1]}`)
						end
						if #entry.layers < minimum then
							error(
								`classes.{key}.{phase} : {#entry.layers} couches, il en faut {minimum}`
							)
						end
						local screens, white, tinted = 0, false, false
						for _, layer in entry.layers do
							if SCREEN[layer.fx] then
								screens += 1
							end
							if layer.c == "white" or layer.c2 == "white" or layer.fx == "flash" then
								white = true
							end
							if
								layer.c == "primary"
								or layer.c == "secondary"
								or layer.c == "dark"
							then
								tinted = true
							end
						end
						if screens > 3 then
							error(`classes.{key}.{phase} : {screens} effets d'écran (max 3)`)
						end
						if phase == "impact" and not (white and tinted) then
							error(`classes.{key}.{phase} : il faut un cœur blanc ET une teinte`)
						end
					end
				end
			end
		end)

		it("n'a pas deux familles identiques", function()
			local seen = {}
			for key, move in set do
				local text = signature(move.impact) .. signature(move.cast)
				if seen[text] then
					error(`classes : {key} est identique à {seen[text]}`)
				end
				seen[text] = key
			end
		end)
	end)

	describe("SfxCustom", function()
		it("a un catalogue par coup et par élément", function()
			expect(SfxCustom.catalog["epees.m1_1.swing"]).to.be.ok()
			expect(SfxCustom.catalog["elem.foudre.impact"]).to.be.ok()
		end)
	end)
end
