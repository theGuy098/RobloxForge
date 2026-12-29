--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local BossScaling = Loader.load("logic", "BossScaling")

return function()
	describe("factors : adaptation au nombre de joueurs", function()
		it("ne change rien à un joueur", function()
			local f = BossScaling.factors(1)
			expect(f.hpMul).to.equal(1)
			expect(f.damageMul).to.equal(1)
			expect(f.addsMul).to.equal(1)
		end)

		it("donne ×3,2 de PV à cinq joueurs", function()
			expect(BossScaling.factors(5).hpMul).to.be.near(3.2, 1e-9)
		end)

		it("plafonne à dix joueurs", function()
			expect(BossScaling.factors(10).hpMul).to.equal(BossScaling.factors(50).hpMul)
			expect(BossScaling.factors(10).addsMul).to.equal(BossScaling.factors(11).addsMul)
		end)

		it("reste monotone : les PV ne baissent jamais quand on ajoute un joueur", function()
			local previous = 0
			for count = 1, 15 do
				local hp = BossScaling.factors(count).hpMul
				expect(hp >= previous).to.equal(true)
				previous = hp
			end
		end)

		it("ne fait aucun saut brutal entre deux joueurs consécutifs", function()
			for count = 1, 9 do
				local step = BossScaling.factors(count + 1).hpMul - BossScaling.factors(count).hpMul
				expect(step < 1).to.equal(true)
			end
		end)

		it("ajoute moins de PV à chaque joueur supplémentaire (courbe douce)", function()
			local first = BossScaling.factors(2).hpMul - BossScaling.factors(1).hpMul
			local later = BossScaling.factors(9).hpMul - BossScaling.factors(8).hpMul
			expect(later < first).to.equal(true)
		end)

		it("est déterministe : mêmes entrées, mêmes sorties", function()
			local a = BossScaling.factors(7)
			local b = BossScaling.factors(7)
			expect(a.hpMul).to.equal(b.hpMul)
			expect(a.damageMul).to.equal(b.damageMul)
		end)

		it("ramène une valeur fractionnaire à l'entier inférieur", function()
			expect(BossScaling.factors(4.9).hpMul).to.equal(BossScaling.factors(4).hpMul)
		end)

		it("traite zéro, négatif et absent comme un joueur", function()
			expect(BossScaling.factors(0).hpMul).to.equal(1)
			expect(BossScaling.factors(-3).hpMul).to.equal(1)
			expect(BossScaling.factors(nil).hpMul).to.equal(1)
		end)

		it("traite NaN comme un joueur", function()
			expect(BossScaling.factors(0 / 0).hpMul).to.equal(1)
		end)

		it("augmente les dégâts et les invocations de façon linéaire", function()
			expect(BossScaling.factors(3).damageMul).to.be.near(1.1, 1e-9)
			expect(BossScaling.factors(3).addsMul).to.be.near(1.3, 1e-9)
		end)

		it("garde des multiplicateurs toujours strictement positifs", function()
			for count = 0, 12 do
				local f = BossScaling.factors(count)
				expect(f.hpMul > 0).to.equal(true)
				expect(f.damageMul >= 1).to.equal(true)
				expect(f.addsMul >= 1).to.equal(true)
			end
		end)
	end)

	describe("lootShare : partage du butin", function()
		it("partage proportionnellement aux dégâts entre joueurs éligibles", function()
			local shares = BossScaling.lootShare({ "a", "b" }, { a = 300, b = 100 })
			expect(shares.a).to.be.near(0.75, 1e-9)
			expect(shares.b).to.be.near(0.25, 1e-9)
		end)

		it("donne une somme de parts égale à 1", function()
			local shares = BossScaling.lootShare({ "a", "b", "c" }, { a = 1, b = 2, c = 3 })
			expect(shares.a + shares.b + shares.c).to.be.near(1, 1e-9)
		end)

		it("exclut un joueur sous 5 % des dégâts du boss", function()
			-- Total 1000 : « c » fait 40, soit 4 %, et n'est pas éligible.
			local shares = BossScaling.lootShare({ "a", "b", "c" }, { a = 580, b = 380, c = 40 })
			expect(shares.c).to.equal(nil)
			expect(shares.a + shares.b).to.be.near(1, 1e-9)
		end)

		it("inclut un joueur pile à 5 % des dégâts", function()
			local shares = BossScaling.lootShare({ "a", "b" }, { a = 95, b = 5 })
			expect(shares.b).to.be.near(5 / 100, 1e-9)
		end)

		it("compte les dégâts d'un contributeur absent pour le seuil", function()
			-- « absent » a fait 900 : le total est 1000, « a » (40) reste sous 5 % et perd sa part.
			local shares = BossScaling.lootShare({ "a", "b" }, { a = 40, b = 60, absent = 900 })
			expect(shares.a).to.equal(nil)
			expect(shares.b).to.be.near(1, 1e-9)
		end)

		it("ne donne pas de part à un joueur sans dégât", function()
			local shares = BossScaling.lootShare({ "a", "b" }, { a = 10 })
			expect(shares.b).to.equal(nil)
			expect(shares.a).to.be.near(1, 1e-9)
		end)

		it("garantit au moins un bénéficiaire même si personne n'atteint le seuil", function()
			local damage = {}
			local players = {}
			for index = 1, 30 do
				local id = "j" .. index
				table.insert(players, id)
				damage[id] = 1
			end
			-- 30 joueurs à 1 : chacun vaut 3,3 % : personne n'est éligible, le meilleur reçoit tout.
			local shares = BossScaling.lootShare(players, damage)
			expect(shares.j1).to.be.near(1, 1e-9)
		end)

		it("départage les ex æquo par l'ordre de la liste des participants", function()
			local shares = BossScaling.lootShare({ "x", "y" }, { x = 10, y = 10 })
			expect(shares.x).to.be.near(0.5, 1e-9)
			expect(shares.y).to.be.near(0.5, 1e-9)
		end)

		it("ignore un identifiant présent deux fois dans la liste", function()
			local shares = BossScaling.lootShare({ "a", "a", "b" }, { a = 50, b = 50 })
			expect(shares.a).to.be.near(0.5, 1e-9)
		end)

		it("renvoie une table vide quand personne n'a infligé de dégâts", function()
			local shares = BossScaling.lootShare({ "a", "b" }, {})
			expect(next(shares)).to.equal(nil)
		end)

		it("ignore les dégâts négatifs ou non finis", function()
			local shares = BossScaling.lootShare({ "a", "b" }, { a = 10, b = -50 })
			expect(shares.a).to.be.near(1, 1e-9)
			expect(shares.b).to.equal(nil)
		end)
	end)

	describe("split", function()
		it("ne crée ni ne perd rien, et suit les parts", function()
			for total = 0, 20 do
				local amounts = BossScaling.split(total, { 0.5, 0.3, 0.2 })
				expect(amounts[1] + amounts[2] + amounts[3]).to.equal(total)
				expect(amounts[1] >= amounts[3]).to.equal(true)
			end
		end)
		it("départage les restes égaux par l'ordre de la liste", function()
			local amounts = BossScaling.split(1, { 0.5, 0.5 })
			expect(amounts[1]).to.equal(1)
			expect(amounts[2]).to.equal(0)
		end)
	end)
end
