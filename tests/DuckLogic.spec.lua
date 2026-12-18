--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DuckLogic = Loader.load("logic", "DuckLogic")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-9
end

return function()
	describe("cible de l'attribut MusicDuck", function()
		it("garde une cible valide telle quelle", function()
			expect(DuckLogic.target(0.5)).to.equal(0.5)
			expect(DuckLogic.target(0)).to.equal(0)
			expect(DuckLogic.target(1)).to.equal(1)
		end)

		it("plafonne une cible au-dessus de 1", function()
			expect(DuckLogic.target(3)).to.equal(1)
		end)

		it("ramène une cible négative à 0", function()
			expect(DuckLogic.target(-0.4)).to.equal(0)
		end)

		it("traite une valeur absente, NaN ou infinie comme 0", function()
			expect(DuckLogic.target(nil)).to.equal(0)
			expect(DuckLogic.target(0 / 0)).to.equal(0)
			expect(DuckLogic.target(math.huge)).to.equal(0)
			expect(DuckLogic.target(-math.huge)).to.equal(0)
		end)

		it("traite un texte ou un booléen comme 0", function()
			expect(DuckLogic.target("0.8")).to.equal(0)
			expect(DuckLogic.target(true)).to.equal(0)
		end)
	end)

	describe("lissage du niveau", function()
		it("monte vers la cible sans la dépasser", function()
			local level = DuckLogic.step(0, 1, DuckLogic.ATTACK_SECONDS / 2)
			expect(level > 0).to.be.ok()
			expect(level < 1).to.be.ok()
			expect(DuckLogic.step(0, 0.3, 100)).to.equal(0.3)
		end)

		it("atteint la cible après le temps d'attaque", function()
			expect(near(DuckLogic.step(0, 1, DuckLogic.ATTACK_SECONDS), 1)).to.be.ok()
		end)

		it("redescend plus lentement qu'elle ne monte", function()
			expect(DuckLogic.RELEASE_SECONDS > DuckLogic.ATTACK_SECONDS).to.be.ok()
			local up = DuckLogic.step(0, 1, 0.2)
			local down = 1 - DuckLogic.step(1, 0, 0.2)
			expect(up > down).to.be.ok()
		end)

		it("revient à 0 après le temps de relâchement", function()
			-- Un pas est plafonné à MAX_STEP_SECONDS : on enchaîne donc les pas pour couvrir RELEASE_SECONDS.
			local level = 1
			local steps = math.ceil(DuckLogic.RELEASE_SECONDS / DuckLogic.MAX_STEP_SECONDS)
			for _ = 1, steps do
				level = DuckLogic.step(level, 0, DuckLogic.RELEASE_SECONDS / steps)
			end
			expect(near(level, 0)).to.be.ok()
		end)

		it("ne bouge pas quand le niveau est déjà sur la cible", function()
			expect(DuckLogic.step(0.6, 0.6, 1)).to.equal(0.6)
		end)

		it("plafonne un pas de temps trop long", function()
			local capped = DuckLogic.step(1, 0, DuckLogic.MAX_STEP_SECONDS)
			expect(near(DuckLogic.step(1, 0, 10), capped)).to.be.ok()
		end)

		it("ignore un pas de temps invalide ou nul", function()
			expect(DuckLogic.step(0.4, 1, 0)).to.equal(0.4)
			expect(DuckLogic.step(0.4, 1, -2)).to.equal(0.4)
			expect(DuckLogic.step(0.4, 1, 0 / 0)).to.equal(0.4)
			expect(DuckLogic.step(0.4, 1, nil)).to.equal(0.4)
		end)

		it("traite un niveau courant invalide comme 0", function()
			expect(DuckLogic.step(nil, 0, 1)).to.equal(0)
			expect(DuckLogic.step(0 / 0, 0, 1)).to.equal(0)
		end)

		it("reste dans l'intervalle 0 à 1 quelles que soient les entrées", function()
			local level = 0
			for index = 1, 200 do
				local target = if index % 3 == 0 then 1 else -1
				level = DuckLogic.step(level, target, 0.1)
				expect(level >= 0).to.be.ok()
				expect(level <= 1).to.be.ok()
			end
		end)
	end)

	describe("gain appliqué à la musique", function()
		it("vaut 1 sans atténuation", function()
			expect(DuckLogic.gain(0)).to.equal(1)
		end)

		it("vaut MIN_GAIN au plus bas", function()
			expect(near(DuckLogic.gain(1), DuckLogic.MIN_GAIN)).to.be.ok()
		end)

		it("ne descend jamais sous le plancher", function()
			expect(DuckLogic.gain(5) >= DuckLogic.MIN_GAIN).to.be.ok()
		end)

		it("baisse de façon linéaire avec le niveau", function()
			expect(near(DuckLogic.gain(0.5), 1 - 0.5 * (1 - DuckLogic.MIN_GAIN))).to.be.ok()
		end)

		it("traite un niveau invalide comme 0, donc sans atténuation", function()
			expect(DuckLogic.gain(nil)).to.equal(1)
			expect(DuckLogic.gain(0 / 0)).to.equal(1)
		end)
	end)
end
