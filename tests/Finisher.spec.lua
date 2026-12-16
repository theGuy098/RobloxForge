--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Finisher = Loader.load("logic", "Finisher")
local FinisherData = Loader.load("data", "FinisherData")

local rules = Finisher.new(FinisherData)

local function kill(overrides)
	local base = { victim = "monster", boss = false, roll = 0, sinceLast = 1000 }
	for key, value in overrides or {} do
		base[key] = value
	end
	return base
end

return function()
	describe("données", function()
		it("propose au moins 6 finitions aux identifiants uniques", function()
			expect(#FinisherData.list >= 6).to.equal(true)
			local seen = {}
			for _, entry in FinisherData.list do
				expect(seen[entry.id]).to.equal(nil)
				seen[entry.id] = true
			end
		end)

		it("donne un nom, une rareté connue et une durée de 2 à 4 secondes", function()
			local rarities = { commune = true, rare = true, epique = true, legendaire = true }
			for _, entry in FinisherData.list do
				expect(#entry.name > 0).to.equal(true)
				expect(rarities[entry.rarity]).to.equal(true)
				expect(entry.duration >= 2 and entry.duration <= 4).to.equal(true)
			end
		end)

		it("a une finition par défaut qui existe", function()
			expect(rules.get(FinisherData.default)).to.be.ok()
		end)
	end)

	describe("choix", function()
		it("retombe sur la finition par défaut pour un choix inconnu", function()
			expect(rules.resolve("inconnue").id).to.equal(FinisherData.default)
			expect(rules.resolve(nil).id).to.equal(FinisherData.default)
			expect(rules.resolve(42).id).to.equal(FinisherData.default)
			expect(rules.resolve("prisme").id).to.equal("prisme")
		end)
	end)

	describe("déclenchement", function()
		it("joue toujours contre un joueur ou un boss", function()
			expect(rules.triggers(kill({ victim = "player", roll = 0.99, sinceLast = 0 }))).to.equal(
				true
			)
			expect(rules.triggers(kill({ boss = true, roll = 0.99, sinceLast = 0 }))).to.equal(true)
		end)

		it("ne joue qu'une fois sur quatre contre un monstre ordinaire", function()
			expect(rules.triggers(kill({ roll = 0.24 }))).to.equal(true)
			expect(rules.triggers(kill({ roll = 0.25 }))).to.equal(false)
		end)

		it("respecte le délai entre deux finitions", function()
			expect(rules.triggers(kill({ sinceLast = 1 }))).to.equal(false)
		end)
	end)

	describe("diffusion et étapes", function()
		it("limite la portée", function()
			expect(rules.hears(10)).to.equal(true)
			expect(rules.hears(FinisherData.rules.broadcastRadius + 1)).to.equal(false)
		end)

		it("borne l'avancement d'une étape entre 0 et 1", function()
			expect(Finisher.phase(0, 1, 2)).to.equal(0)
			expect(Finisher.phase(1.5, 1, 2)).to.equal(0.5)
			expect(Finisher.phase(3, 1, 2)).to.equal(1)
			expect(Finisher.phase(1, 1, 1)).to.equal(1)
		end)
	end)
end
