--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local FlushPolicy = Loader.load("logic", "FlushPolicy")

-- Construit une table imbriquée de profondeur donnée (une seule feuille, à la fin).
local function nested(depth: number, leaf: any): any
	local value = leaf
	for _ = 1, depth do
		value = { child = value }
	end
	return value
end

return function()
	describe("décision de flush", function()
		it(
			"ne réécrit jamais un profil propre, même si la dernière écriture est récente",
			function()
				local plan = FlushPolicy.decide({ dirty = false, lastWriteAt = 100, now = 101 })
				expect(plan.decision).to.equal("skip")
				expect(plan.waitSeconds).to.equal(0)
			end
		)

		it("accepte un profil propre sans horloge valide, car rien n'est écrit", function()
			local plan = FlushPolicy.decide({ dirty = false, lastWriteAt = nil, now = 0 / 0 })
			expect(plan.decision).to.equal("skip")
		end)

		it("écrit un profil sale qui n'a jamais été écrit", function()
			local plan = FlushPolicy.decide({ dirty = true, lastWriteAt = nil, now = 50 })
			expect(plan.decision).to.equal("write")
			expect(plan.waitSeconds).to.equal(0)
		end)

		it(
			"écrit un profil sale dont la dernière écriture date d'au moins l'intervalle",
			function()
				local plan = FlushPolicy.decide({ dirty = true, lastWriteAt = 100, now = 100 + 30 })
				expect(plan.decision).to.equal("write")
			end
		)

		it("accepte la borne exacte de l'intervalle minimal", function()
			local now = 100 + FlushPolicy.MIN_INTERVAL_SECONDS
			local plan = FlushPolicy.decide({ dirty = true, lastWriteAt = 100, now = now })
			expect(plan.decision).to.equal("write")
		end)

		it("fait attendre le reste de l'intervalle après une écriture récente", function()
			local plan = FlushPolicy.decide({ dirty = true, lastWriteAt = 100, now = 102 })
			expect(plan.decision).to.equal("wait")
			expect(plan.waitSeconds).to.equal(FlushPolicy.MIN_INTERVAL_SECONDS - 2)
		end)

		it("attend l'intervalle complet quand l'écriture précédente est à l'instant", function()
			local plan = FlushPolicy.decide({ dirty = true, lastWriteAt = 100, now = 100 })
			expect(plan.decision).to.equal("wait")
			expect(plan.waitSeconds).to.equal(FlushPolicy.MIN_INTERVAL_SECONDS)
		end)

		it("plafonne l'attente à l'intervalle quand l'horloge a reculé", function()
			local plan = FlushPolicy.decide({ dirty = true, lastWriteAt = 100, now = 90 })
			expect(plan.decision).to.equal("wait")
			expect(plan.waitSeconds).to.equal(FlushPolicy.MIN_INTERVAL_SECONDS)
		end)

		it("refuse une horloge courante NaN pour un profil sale", function()
			local plan = FlushPolicy.decide({ dirty = true, lastWriteAt = nil, now = 0 / 0 })
			expect(plan.decision).to.equal("refuse")
		end)

		it("refuse une horloge courante infinie pour un profil sale", function()
			local plan = FlushPolicy.decide({ dirty = true, lastWriteAt = 1, now = math.huge })
			expect(plan.decision).to.equal("refuse")
		end)

		it("refuse une dernière écriture non finie", function()
			local plan = FlushPolicy.decide({ dirty = true, lastWriteAt = 0 / 0, now = 10 })
			expect(plan.decision).to.equal("refuse")
		end)

		it("garde la durée d'attente dans les bornes [0, intervalle]", function()
			for elapsed = 0, FlushPolicy.MIN_INTERVAL_SECONDS do
				local plan = FlushPolicy.decide({ dirty = true, lastWriteAt = 0, now = elapsed })
				expect(plan.waitSeconds >= 0).to.equal(true)
				expect(plan.waitSeconds <= FlushPolicy.MIN_INTERVAL_SECONDS).to.equal(true)
			end
		end)

		it("donne le même plan pour les mêmes entrées (déterminisme)", function()
			local input = { dirty = true, lastWriteAt = 40, now = 43 }
			local first = FlushPolicy.decide(input)
			local second = FlushPolicy.decide(input)
			expect(first.decision).to.equal(second.decision)
			expect(first.waitSeconds).to.equal(second.waitSeconds)
		end)

		it("fixe l'intervalle minimal à 6 secondes", function()
			expect(FlushPolicy.MIN_INTERVAL_SECONDS).to.equal(6)
		end)
	end)

	describe("comparaison de contenus", function()
		it("reconnaît deux tables imbriquées identiques par leur valeur", function()
			local a =
				{ level = 3, inventory = { { id = "sword", count = 1 } }, flags = { done = true } }
			local b =
				{ level = 3, inventory = { { id = "sword", count = 1 } }, flags = { done = true } }
			expect(FlushPolicy.sameContent(a, b)).to.equal(true)
		end)

		it("détecte une valeur différente en profondeur", function()
			local a = { season = { claimedFree = { ["3"] = true } } }
			local b = { season = { claimedFree = { ["3"] = false } } }
			expect(FlushPolicy.sameContent(a, b)).to.equal(false)
		end)

		it("détecte une clé en plus ou en moins", function()
			expect(FlushPolicy.sameContent({ a = 1 }, { a = 1, b = 2 })).to.equal(false)
			expect(FlushPolicy.sameContent({ a = 1, b = 2 }, { a = 1 })).to.equal(false)
		end)

		it("ne confond pas une table et une valeur scalaire", function()
			expect(FlushPolicy.sameContent({ 1 }, 1)).to.equal(false)
			expect(FlushPolicy.sameContent("", {})).to.equal(false)
		end)

		it("accepte 1 et 1.0 comme égaux, comme après un aller-retour JSON", function()
			expect(FlushPolicy.sameContent({ xp = 1 }, { xp = 1.0 })).to.equal(true)
		end)

		it("ne considère jamais NaN comme égal à lui-même", function()
			expect(FlushPolicy.sameContent(0 / 0, 0 / 0)).to.equal(false)
			expect(FlushPolicy.sameContent({ xp = 0 / 0 }, { xp = 0 / 0 })).to.equal(false)
		end)

		it("compare les tables vides et distingue une table vide d'une table non vide", function()
			expect(FlushPolicy.sameContent({}, {})).to.equal(true)
			expect(FlushPolicy.sameContent({}, { x = 1 })).to.equal(false)
		end)

		it("tient compte de l'ordre des éléments d'un tableau", function()
			expect(FlushPolicy.sameContent({ 1, 2 }, { 2, 1 })).to.equal(false)
			expect(FlushPolicy.sameContent({ 1, 2 }, { 1, 2 })).to.equal(true)
		end)

		it("distingue chaînes et booléens différents", function()
			expect(FlushPolicy.sameContent("a", "b")).to.equal(false)
			expect(FlushPolicy.sameContent(true, false)).to.equal(false)
			expect(FlushPolicy.sameContent("a", "a")).to.equal(true)
		end)

		it("considère « différent » tout type non JSON, comme une fonction", function()
			local fn = function() end
			expect(FlushPolicy.sameContent(fn, fn)).to.equal(false)
		end)

		it("répond « différent » au-delà de la profondeur maximale, sans boucler", function()
			local deep = nested(FlushPolicy.MAX_DEPTH + 5, 1)
			local otherDeep = nested(FlushPolicy.MAX_DEPTH + 5, 1)
			expect(FlushPolicy.sameContent(deep, otherDeep)).to.equal(false)
		end)

		it("compare correctement une profondeur juste sous le plafond", function()
			local a = nested(FlushPolicy.MAX_DEPTH - 2, "x")
			local b = nested(FlushPolicy.MAX_DEPTH - 2, "x")
			expect(FlushPolicy.sameContent(a, b)).to.equal(true)
		end)
	end)
end
