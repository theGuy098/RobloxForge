--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
-- PLAN_DIRECTEUR 11.2 : une heure de combat, de forge, de récolte, de commerce, d'exploration, de soin ou
-- d'enquête donne la même expérience, à 10 % près. Les chiffres viennent de simulations/params.json
-- (section « activites ») ; l'expérience du combat vient de ProgressionData. Même modèle que
-- simulations/sim_activites.py : gestes par heure = min(cadence x part active, ressource / ressource par geste).
-- Exécuté seulement sous Lune.
local Progression = Loader.load("logic", "Progression")
local ProgressionData = Loader.load("data", "ProgressionData")

return function()
	if game ~= nil then
		return
	end
	local fs = (require :: any)("@lune/fs")
	local serde = (require :: any)("@lune/serde")
	local params = serde.decode("json", fs.readFile("simulations/params.json"))
	local progression = Progression.new(ProgressionData.xp)
	local activities = params.activites

	local function combatXpPerHour(level)
		local perMinute = ProgressionData.xp.monstersPerMinute
		return 60 * perMinute * progression.xpPerMonster(level)
	end

	local function xpPerHour(line, level)
		local gestures = math.min(
			line.cadence_par_heure * line.part_active,
			line.ressource_par_heure / line.ressource_par_geste
		)
		return gestures * line.xp_par_geste * progression.xpPerMinute(level)
	end

	-- Écarts qui dépassent la tolérance : à l'heure de combat, ou entre la plus et la moins généreuse.
	local function violations(lines)
		local found = {}
		for _, level in activities.niveaux_controles do
			local reference = combatXpPerHour(level)
			local low, high = reference, reference
			for name, line in lines do
				local xp = xpPerHour(line, level)
				low, high = math.min(low, xp), math.max(high, xp)
				if math.abs(xp / reference - 1) > activities.tolerance_relative then
					table.insert(found, name .. "@" .. level)
				end
			end
			if high / low - 1 > activities.tolerance_relative then
				table.insert(found, "spread@" .. level)
			end
		end
		return found
	end

	describe("une heure vaut une heure (plan 11.2)", function()
		it("a une ligne par activité du plan, chacune avec son frein", function()
			for _, name in { "forge", "recolte", "commerce", "exploration", "soin", "enquete" } do
				local line = activities.lignes[name]
				expect(line ~= nil).to.equal(true)
				expect(type(line.frein) == "string" and #line.frein > 0).to.equal(true)
				expect(line.ressource_par_geste > 0 and line.part_active > 0).to.equal(true)
			end
		end)

		it("donne la même expérience à 10 % près à chaque niveau contrôlé", function()
			expect(#violations(activities.lignes)).to.equal(0)
		end)

		it("échoue quand une activité s'écarte de plus de la tolérance", function()
			local generous = table.clone(activities.lignes)
			generous.forge = table.clone(generous.forge)
			generous.forge.xp_par_geste *= 1.2
			expect(#violations(generous) > 0).to.equal(true)
			local unbraked = table.clone(activities.lignes)
			unbraked.soin = table.clone(unbraked.soin)
			unbraked.soin.ressource_par_heure = 10000
			expect(#violations(unbraked) > 0).to.equal(true)
		end)
	end)
end
