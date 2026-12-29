--!nocheck
-- Effets de statut posés par les finishers, joués par le serveur (drapeau `statuts`, éteint).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Statuts = Loader.load("logic", "combat/Statuts")

local function coup(overrides)
	local result = {
		category = "batons_feu",
		finisher = true,
		boss = false,
		now = 0,
		auteur = "joueur",
		coup = 100,
	}
	for key, value in overrides or {} do
		result[key] = value
	end
	return result
end

local function toujours()
	return true
end

return function()
	describe("Statuts de combat", function()
		it("ne pose un statut que sur un finisher d'une arme qui en a un", function()
			local board = Statuts.new()
			expect(Statuts.frapper(board, "a", "A", coup({ finisher = false }))).to.equal(nil)
			expect(Statuts.frapper(board, "a", "A", coup({ category = "epees" }))).to.equal(nil)
			expect(Statuts.frapper(board, "a", "A", coup())).to.equal("brulure")
		end)

		it("brûle chaque seconde en proportion du coup de base, puis s'arrête", function()
			local board = Statuts.new()
			Statuts.frapper(board, "a", "A", coup())
			local total = 0
			for step = 1, 40 do
				for _, state in Statuts.avancer(board, step * 0.25, toujours) do
					for _, hurt in state.degats do
						expect(hurt.auteur).to.equal("joueur")
						total += hurt.montant
					end
				end
			end
			-- 6 ticks de 1,5 % d'une vie de référence de 12 coups de 100.
			expect(total).to.be.near(108)
			expect(next(board)).to.equal(nil)
		end)

		it("gèle : ralentit puis immobilise, mais jamais un boss", function()
			local board = Statuts.new()
			expect(
				Statuts.frapper(board, "b", "B", coup({ category = "batons_givre", boss = true }))
			).to.equal(nil)
			Statuts.frapper(board, "a", "A", coup({ category = "batons_givre" }))
			expect(Statuts.avancer(board, 1, toujours)[1].lenteur).to.equal(0.5)
			expect(Statuts.avancer(board, 3, toujours)[1].lenteur).to.equal(1)
		end)

		it("écrit un ralentissement puis un gel, sans empiler les entrées", function()
			local effects = {}
			Statuts.ralentir(effects, 0.5, 0, 0.5)
			expect(effects[1].type).to.equal("slow")
			Statuts.ralentir(effects, 1, 1, 0.5)
			expect(#effects).to.equal(1)
			expect(effects[1].type).to.equal("freeze")
		end)

		it("oublie un monstre mort", function()
			local board = Statuts.new()
			Statuts.frapper(board, "a", "A", coup())
			local states = Statuts.avancer(board, 2, function()
				return false
			end)
			expect(#states).to.equal(0)
			expect(next(board)).to.equal(nil)
		end)

		it("refuse un coup de base abîmé", function()
			local board = Statuts.new()
			expect(Statuts.frapper(board, "a", "A", coup({ coup = 0 / 0 }))).to.equal(nil)
			expect(Statuts.frapper(board, "a", "A", coup({ coup = -5 }))).to.equal(nil)
		end)
	end)
end
