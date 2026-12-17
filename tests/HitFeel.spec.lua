--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local HitFeel = Loader.load("logic", "HitFeel")
local HitFeelData = Loader.load("data", "HitFeelData")
local SfxData = Loader.load("data", "SfxData")

-- Balayage déterministe du temps, du négatif jusqu'au-delà de toute durée raisonnable.
local function sweep(profile, count)
	local values = {}
	for index = 0, count do
		local t = -0.2 + index * (profile.shake.duration + 0.4) / count
		local x, y, roll = HitFeel.shake(profile, t)
		table.insert(values, { x, y, roll })
	end
	return values
end

return function()
	describe("classement d'un coup", function()
		it("un coup mortel l'emporte sur tout le reste", function()
			expect(HitFeel.classify(999, 100, true, true, true, true)).to.equal("killed")
		end)

		it("un coup subi par le joueur local passe avant la parade et le critique", function()
			expect(HitFeel.classify(5, 100, true, false, true, true)).to.equal("hurt")
		end)

		it("une parade passe avant le critique", function()
			expect(HitFeel.classify(5, 100, true, false, true, false)).to.equal("blocked")
		end)

		it("un critique est classé critique même s'il est petit", function()
			expect(HitFeel.classify(1, 100, true, false, false, false)).to.equal("critical")
		end)

		it("un coup dont la part de vie atteint le seuil lourd est lourd", function()
			local heavy = HitFeelData.thresholds.heavy
			expect(HitFeel.classify(heavy * 100, 100, false, false, false, false)).to.equal("heavy")
		end)

		it("un coup dont la part de vie atteint le seuil moyen est moyen", function()
			local medium = HitFeelData.thresholds.medium
			expect(HitFeel.classify(medium * 100, 100, false, false, false, false)).to.equal(
				"medium"
			)
		end)

		it("un petit coup reste léger", function()
			expect(HitFeel.classify(1, 100, false, false, false, false)).to.equal("light")
		end)

		it("des dégâts nuls, négatifs ou NaN donnent un coup léger", function()
			expect(HitFeel.classify(0, 100, false, false, false, false)).to.equal("light")
			expect(HitFeel.classify(-50, 100, false, false, false, false)).to.equal("light")
			expect(HitFeel.classify(0 / 0, 100, false, false, false, false)).to.equal("light")
		end)

		it("sans points de vie maximum fiables, le coup reste léger", function()
			expect(HitFeel.classify(500, 0, false, false, false, false)).to.equal("light")
			expect(HitFeel.classify(500, -10, false, false, false, false)).to.equal("light")
			expect(HitFeel.classify(500, 0 / 0, false, false, false, false)).to.equal("light")
		end)

		it("un coup qui dépasse la vie maximum reste lourd et ne casse rien", function()
			expect(HitFeel.classify(10000, 100, false, false, false, false)).to.equal("heavy")
		end)
	end)

	describe("profil d'un coup", function()
		it("une catégorie inconnue retombe sur la catégorie par défaut", function()
			local profile = HitFeel.profile("n_importe_quoi", "chair")
			expect(profile.category).to.equal(HitFeelData.defaultCategory)
		end)

		it("une matière inconnue ne fait pas échouer le profil", function()
			local profile = HitFeel.profile("heavy", "gelee")
			expect(profile.category).to.equal("heavy")
			expect(profile.sound).to.equal(HitFeelData.materials[HitFeelData.defaultMaterial].sound)
		end)

		it("une matière métallique donne son son propre sur un coup normal", function()
			expect(HitFeel.profile("medium", "metal").sound).to.equal("metal")
		end)

		it("une matière sans cue dédié garde le son générique de la catégorie", function()
			expect(HitFeel.profile("heavy", "magie").sound).to.equal("hitHeavy")
		end)

		it("une parade garde son propre son même sur du métal", function()
			expect(HitFeel.profile("blocked", "metal").sound).to.equal("block")
		end)

		it("la hauteur combine la catégorie et la matière", function()
			local base = HitFeelData.categories.heavy.impact.pitch
			local material = HitFeelData.materials.roche.pitch
			expect(math.abs(HitFeel.profile("heavy", "roche").pitch - base * material) < 1e-9).to.equal(
				true
			)
		end)

		it("renvoie une copie : modifier le profil ne touche pas aux données", function()
			local profile = HitFeel.profile("critical", "chair")
			profile.flash.color[1] = 0
			profile.shake.amplitude = 99
			expect(HitFeelData.categories.critical.flash.color[1]).to.equal(255)
			expect(HitFeelData.categories.critical.shake.amplitude).to.never.equal(99)
		end)

		it("l'arrêt sur image reste entre 0 et 0,12 s pour toutes les catégories", function()
			for name in HitFeelData.categories do
				local hitStop = HitFeel.profile(name, "chair").hitStop
				expect(hitStop >= 0).to.equal(true)
				expect(hitStop <= 0.12).to.equal(true)
			end
		end)

		it("le mode réduction de mouvement coupe tremblement, roulis, arrêt et recul", function()
			local profile = HitFeel.profile("killed", "chair", true)
			expect(profile.hitStop).to.equal(0)
			expect(profile.shake.amplitude).to.equal(0)
			expect(profile.shake.roll).to.equal(0)
			expect(profile.recoil).to.equal(0)
		end)

		it("le mode réduction de mouvement garde le flash et le son", function()
			local profile = HitFeel.profile("killed", "metal", true)
			expect(profile.flash.duration > 0).to.equal(true)
			expect(profile.sound).to.equal("metal")
		end)

		it("tous les sons de catégorie et de matière existent dans SfxData.combat", function()
			for _, category in HitFeelData.categories do
				expect(SfxData.combat[category.sound]).to.never.equal(nil)
			end
			for _, material in HitFeelData.materials do
				if material.sound ~= nil then
					expect(SfxData.combat[material.sound]).to.never.equal(nil)
				end
			end
		end)
	end)

	describe("tremblement", function()
		it("part de zéro dans les bornes de l'amplitude et du roulis", function()
			local profile = HitFeel.profile("heavy", "chair")
			local x, y, roll = HitFeel.shake(profile, 0)
			expect(math.abs(x) <= profile.shake.amplitude).to.equal(true)
			expect(math.abs(y) <= profile.shake.amplitude).to.equal(true)
			expect(math.abs(roll) <= profile.shake.roll).to.equal(true)
		end)

		it("est nul à partir de sa durée", function()
			local profile = HitFeel.profile("heavy", "chair")
			local x, y, roll = HitFeel.shake(profile, profile.shake.duration)
			expect(x).to.equal(0)
			expect(y).to.equal(0)
			expect(roll).to.equal(0)
		end)

		it("est nul avant le coup", function()
			local x, y, roll = HitFeel.shake(HitFeel.profile("heavy", "chair"), -0.01)
			expect(x).to.equal(0)
			expect(y).to.equal(0)
			expect(roll).to.equal(0)
		end)

		it("ne produit jamais de NaN ni de valeur hors bornes", function()
			for name in HitFeelData.categories do
				local profile = HitFeel.profile(name, "chair")
				for _, values in sweep(profile, 200) do
					for _, value in values do
						expect(value == value).to.equal(true)
						expect(math.abs(value) < math.huge).to.equal(true)
					end
					expect(math.abs(values[1]) <= profile.shake.amplitude + 1e-9).to.equal(true)
					expect(math.abs(values[2]) <= profile.shake.amplitude + 1e-9).to.equal(true)
					expect(math.abs(values[3]) <= profile.shake.roll + 1e-9).to.equal(true)
				end
			end
		end)

		it("est déterministe : le même instant donne le même décalage", function()
			local profile = HitFeel.profile("critical", "bois")
			local ax, ay, ar = HitFeel.shake(profile, 0.07)
			local bx, by, br = HitFeel.shake(profile, 0.07)
			expect(ax).to.equal(bx)
			expect(ay).to.equal(by)
			expect(ar).to.equal(br)
		end)

		it("s'amortit : l'amplitude de fin est plus faible que celle du début", function()
			local profile = HitFeel.profile("killed", "chair")
			local early = 0
			local late = 0
			for index = 0, 50 do
				local startX = HitFeel.shake(profile, index * 0.001)
				local endX = HitFeel.shake(profile, profile.shake.duration * 0.9 + index * 0.0001)
				early = math.max(early, math.abs(startX))
				late = math.max(late, math.abs(endX))
			end
			expect(late < early).to.equal(true)
		end)

		it("une durée nulle ou une fréquence invalide ne casse pas le calcul", function()
			local profile = HitFeel.profile("light", "chair")
			profile.shake.duration = 0
			local x, y, roll = HitFeel.shake(profile, 0)
			expect(x).to.equal(0)
			expect(y).to.equal(0)
			expect(roll).to.equal(0)
			profile.shake.duration = 0.1
			profile.shake.frequency = 0 / 0
			local nx = HitFeel.shake(profile, 0.01)
			expect(nx == nx).to.equal(true)
		end)

		it("un tremblement trop fort reste borné par le plafond global", function()
			local profile = HitFeel.profile("light", "chair")
			profile.shake.amplitude = 50
			profile.shake.roll = 40
			for _, values in sweep(profile, 100) do
				expect(math.abs(values[1]) <= HitFeel.MAX_SHAKE + 1e-9).to.equal(true)
				expect(math.abs(values[3]) <= HitFeel.MAX_ROLL + 1e-9).to.equal(true)
			end
		end)
	end)

	describe("recul visuel", function()
		it("est maximal au départ et nul après 0,15 s", function()
			local profile = HitFeel.profile("heavy", "chair")
			expect(HitFeel.recoil(profile, 0)).to.equal(profile.recoil)
			expect(HitFeel.recoil(profile, 0.15)).to.equal(0)
			expect(HitFeel.recoil(profile, -1)).to.equal(0)
		end)
	end)

	describe("fusion des coups rapprochés", function()
		it("l'arrêt total sur 0,5 s ne dépasse jamais 0,15 s", function()
			local entries = {}
			local total = 0
			for index = 0, 9 do
				local now = index * 0.02
				local granted
				entries, granted = HitFeel.stack(entries, HitFeel.profile("critical", "chair"), now)
				total += granted
			end
			expect(total <= HitFeel.HIT_STOP_MAX + 1e-9).to.equal(true)
			expect(total > 0).to.equal(true)
		end)

		it("un nouvel arrêt redevient possible une fois la fenêtre écoulée", function()
			local profile = HitFeel.profile("critical", "chair")
			local entries, first = HitFeel.stack({}, profile, 0)
			local _, blocked = HitFeel.stack(entries, profile, 0.1)
			local _, later = HitFeel.stack(entries, profile, HitFeel.HIT_WINDOW + 0.01)
			expect(first > 0).to.equal(true)
			expect(blocked < first).to.equal(true)
			expect(later).to.equal(math.min(profile.hitStop, HitFeel.HIT_STOP_MAX))
		end)

		it("ne modifie pas la liste d'entrée", function()
			local profile = HitFeel.profile("light", "chair")
			local entries = HitFeel.stack({}, profile, 0)
			local before = #entries
			HitFeel.stack(entries, profile, 0.05)
			expect(#entries).to.equal(before)
		end)

		it("retire les coups expirés de la liste", function()
			local profile = HitFeel.profile("light", "chair")
			local entries = HitFeel.stack({}, profile, 0)
			local kept = HitFeel.stack(entries, profile, 10)
			expect(#kept).to.equal(1)
		end)

		it("un coup sans arrêt sur image n'en consomme pas le budget", function()
			local profile = HitFeel.profile("heavy", "chair", true)
			local entries, granted = HitFeel.stack({}, profile, 0)
			expect(granted).to.equal(0)
			expect(#entries).to.equal(1)
		end)

		it("combine borne le tremblement global à 0,6 stud", function()
			local profile = HitFeel.profile("killed", "chair")
			local entries = {}
			for index = 1, 8 do
				entries = HitFeel.stack(entries, profile, index * 0.001)
			end
			for step = 0, 40 do
				local x, y, roll = HitFeel.combine(entries, 0.01 + step * 0.005)
				expect(math.sqrt(x * x + y * y) <= HitFeel.MAX_SHAKE + 1e-9).to.equal(true)
				expect(math.abs(roll) <= HitFeel.MAX_ROLL + 1e-9).to.equal(true)
			end
		end)

		it("combine sans coup actif renvoie zéro", function()
			local x, y, roll, recoil = HitFeel.combine({}, 1)
			expect(x).to.equal(0)
			expect(y).to.equal(0)
			expect(roll).to.equal(0)
			expect(recoil).to.equal(0)
		end)
	end)
end
