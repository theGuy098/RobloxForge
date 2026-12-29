--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataHealth = Loader.load("logic", "DataHealth")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)

-- Profil sain, à la version courante : chaque test en modifie un seul point.
local function healthy()
	return schema.default(1000)
end

local function hasProblem(report, fragment)
	for _, problem in report.problems do
		if string.find(problem, fragment, 1, true) then
			return true
		end
	end
	return false
end

return function()
	describe("inspect", function()
		it("déclare sain un profil par défaut", function()
			local report = DataHealth.inspect(healthy())
			expect(report.ok).to.equal(true)
			expect(#report.problems).to.equal(0)
		end)

		it("signale un XP NaN, infini ou négatif", function()
			for _, value in { 0 / 0, math.huge, -3 } do
				local data = healthy()
				data.xp = value
				local report = DataHealth.inspect(data)
				expect(report.ok).to.equal(false)
				expect(hasProblem(report, "xp")).to.equal(true)
			end
		end)

		it("signale des écus non entiers et des écus infinis", function()
			local data = healthy()
			data.ecus = 2.5
			expect(DataHealth.inspect(data).ok).to.equal(false)
			data.ecus = math.huge
			expect(DataHealth.inspect(data).ok).to.equal(false)
		end)

		it("signale un niveau nul, négatif ou au-delà du plafond de plausibilité", function()
			local data = healthy()
			data.level = 0
			expect(hasProblem(DataHealth.inspect(data), "level")).to.equal(true)
			data.level = -2
			expect(DataHealth.inspect(data).ok).to.equal(false)
			data.level = DataHealth.MAX_PLAUSIBLE_LEVEL + 1
			expect(DataHealth.inspect(data).ok).to.equal(false)
		end)

		it("accepte un niveau exactement à la borne de plausibilité", function()
			local data = healthy()
			data.level = DataHealth.MAX_PLAUSIBLE_LEVEL
			expect(hasProblem(DataHealth.inspect(data), "level")).to.equal(false)
		end)

		it("signale les quantités de matériaux et de consommables impossibles", function()
			local data = healthy()
			data.materials = { fer = 1.5, bois = -1, cuir = 0 / 0 }
			data.consumables = { potion = math.huge }
			local report = DataHealth.inspect(data)
			expect(hasProblem(report, "materials.fer")).to.equal(true)
			expect(hasProblem(report, "materials.bois")).to.equal(true)
			expect(hasProblem(report, "materials.cuir")).to.equal(true)
			expect(hasProblem(report, "consumables.potion")).to.equal(true)
			expect(hasProblem(report, "materials.cuir")).to.equal(true)
		end)

		it("signale un inventaire qui n'est pas une table", function()
			local data = healthy()
			data.materials = "beaucoup"
			local report = DataHealth.inspect(data)
			expect(report.ok).to.equal(false)
			expect(hasProblem(report, "materials : table attendue")).to.equal(true)
		end)

		it("signale un objet dont la forme est illisible", function()
			local data = healthy()
			data.items = {
				a1 = "épée",
				a2 = { defId = 3, rarity = "commun", power = 1, damaged = false, itemLevel = 1 },
			}
			local report = DataHealth.inspect(data)
			expect(report.ok).to.equal(false)
			expect(hasProblem(report, "items.a1")).to.equal(true)
			expect(hasProblem(report, "items.a2")).to.equal(true)
		end)

		it("signale une clé non textuelle dans un inventaire", function()
			local data = healthy()
			data.consumables = { [1] = 4 }
			expect(hasProblem(DataHealth.inspect(data), "clé")).to.equal(true)
		end)

		it("ne modifie jamais le profil analysé", function()
			local data = healthy()
			data.ecus = -5
			DataHealth.inspect(data)
			expect(data.ecus).to.equal(-5)
		end)

		it("refuse une donnée qui n'est pas une table", function()
			local report = DataHealth.inspect("texte")
			expect(report.ok).to.equal(false)
			expect(#report.problems).to.equal(1)
		end)
	end)

	describe("repair", function()
		it("ne touche pas un profil sain et ne liste aucune réparation", function()
			local repaired, repairs = DataHealth.repair(healthy())
			expect(#repairs).to.equal(0)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it("ramène un XP ou des écus impossibles à 0, sans les augmenter", function()
			local data = healthy()
			data.xp = 0 / 0
			data.ecus = -40
			local repaired, repairs = DataHealth.repair(data)
			expect(repaired.xp).to.equal(0)
			expect(repaired.ecus).to.equal(0)
			expect(#repairs).to.equal(2)
		end)

		it("arrondit une quantité fractionnaire vers le bas, jamais vers le haut", function()
			local data = healthy()
			data.materials = { fer = 7.99, cuir = 0.4 }
			local repaired = DataHealth.repair(data)
			expect(repaired.materials.fer).to.equal(7)
			expect(repaired.materials.cuir).to.equal(0)
		end)

		it("ramène un niveau hors bornes à la borne la plus proche", function()
			local data = healthy()
			data.level = 0
			expect((DataHealth.repair(data)).level).to.equal(1)
			data.level = DataHealth.MAX_PLAUSIBLE_LEVEL * 4
			expect((DataHealth.repair(data)).level).to.equal(DataHealth.MAX_PLAUSIBLE_LEVEL)
			data.level = math.huge
			expect((DataHealth.repair(data)).level).to.equal(1)
		end)

		it("retire un objet illisible au lieu de l'inventer", function()
			local data = healthy()
			data.items = {
				good = {
					defId = "epee_001",
					itemLevel = 2,
					rarity = "commun",
					power = 4,
					damaged = false,
				},
				bad = { defId = 12, itemLevel = 2, rarity = "commun", power = 4, damaged = false },
			}
			local repaired, repairs = DataHealth.repair(data)
			expect(repaired.items.bad).to.equal(nil)
			expect(repaired.items.good.defId).to.equal("epee_001")
			expect(#repairs).to.equal(1)
		end)

		it("ramène un booléen invalide à sa valeur sûre", function()
			local data = healthy()
			data.introSeen = "oui"
			data.items = {
				a = {
					defId = "epee_001",
					itemLevel = 1,
					rarity = "commun",
					power = 1,
					damaged = nil,
				},
			}
			local repaired = DataHealth.repair(data)
			expect(repaired.introSeen).to.equal(false)
			expect(repaired.items.a.damaged).to.equal(false)
		end)

		it("ne renvoie pas la copie comme profil d'origine", function()
			local data = healthy()
			data.ecus = -1
			local repaired = DataHealth.repair(data)
			expect(repaired).never.to.equal(data)
			expect(data.ecus).to.equal(-1)
		end)

		it("laisse une date de réouverture de coffre illisible intacte et la signale", function()
			local data = healthy()
			data.chests = { coffre_nord = 0 / 0 }
			local repaired, repairs = DataHealth.repair(data)
			expect(repaired.chests.coffre_nord ~= repaired.chests.coffre_nord).to.equal(true)
			expect(#repairs).to.equal(0)
			expect(hasProblem(DataHealth.inspect(data), "coffre_nord")).to.equal(true)
		end)

		it("rend valides les réparations de champs sans contrainte de total", function()
			local data = healthy()
			data.forgeXp = -9
			data.forgeLevel = 2.7
			local repaired = DataHealth.repair(data)
			expect(repaired.forgeXp).to.equal(0)
			expect(repaired.forgeLevel).to.equal(2)
		end)

		it("ne lève pas d'erreur sur une donnée qui n'est pas une table", function()
			local repaired, repairs = DataHealth.repair(nil)
			expect(repaired).to.equal(nil)
			expect(#repairs).to.equal(0)
		end)

		it("répare un profil corrompu de façon idempotente", function()
			local data = healthy()
			data.xp = -1
			data.materials = { fer = 2.5 }
			local once = DataHealth.repair(data)
			local twice, repairsAgain = DataHealth.repair(once)
			expect(#repairsAgain).to.equal(0)
			expect(twice.materials.fer).to.equal(2)
			expect(DataHealth.inspect(once).ok).to.equal(true)
		end)

		it("ne crée pas de richesse : aucune valeur réparée ne dépasse l'originale", function()
			local data = healthy()
			data.ecus = 12.9
			data.materials = { fer = -4, bois = 3.2 }
			local repaired = DataHealth.repair(data)
			expect(repaired.ecus <= 12.9).to.equal(true)
			expect(repaired.materials.fer <= 0).to.equal(true)
			expect(repaired.materials.bois <= 3.2).to.equal(true)
		end)
	end)

	describe("accord entre niveau et points", function()
		-- Niveau 40, points répartis : 3 x 40 + les points de départ.
		local function veteran()
			local data = healthy()
			data.level = 40
			data.stats.Force += 50
			data.unspentPoints = 3 * 40 - 50
			expect((schema.validate(data))).to.equal(true)
			return data
		end

		local function repaired(data)
			local fixed, repairs = DataHealth.repair(data, PlayerDefaults)
			local ok, reason = schema.validate(fixed)
			expect(reason).to.equal(nil)
			expect(ok).to.equal(true)
			expect(#repairs > 0).to.equal(true)
			return fixed
		end

		it("ne touche pas un profil sain", function()
			local _, repairs = DataHealth.repair(veteran(), PlayerDefaults)
			expect(#repairs).to.equal(0)
		end)

		it("retrouve un niveau illisible d'après les points", function()
			for _, bad in { 0 / 0, math.huge, -4, 0, "x" } do
				local data = veteran()
				data.level = bad
				local fixed = repaired(data)
				expect(fixed.level).to.equal(40)
				expect(fixed.stats.Force).to.equal(data.stats.Force)
			end
			local data = veteran()
			data.level = nil
			expect(repaired(data).level).to.equal(40)
		end)

		it("recalcule les points non dépensés quand eux seuls sont illisibles", function()
			local data = veteran()
			data.unspentPoints = 0 / 0
			local fixed = repaired(data)
			expect(fixed.level).to.equal(40)
			expect(fixed.unspentPoints).to.equal(70)
		end)

		it("rend un profil valide quand une stat est absente ou négative", function()
			for _, bad in { -5, 0 / 0, false } do
				local data = veteran()
				data.stats.Force = if bad == false then nil else bad
				expect(repaired(data).level).to.equal(40)
			end
		end)

		it("ramène au total du niveau un profil qui a trop de points", function()
			local data = veteran()
			data.unspentPoints = 100000
			expect(repaired(data).unspentPoints).to.equal(70)
			data = veteran()
			for name in data.stats do
				data.stats[name] = 100000
			end
			repaired(data)
			-- Le niveau et les points sont tous deux illisibles : aucun repère, retour au départ.
			data = veteran()
			data.level = 0 / 0
			data.unspentPoints = 0 / 0
			expect(repaired(data).level).to.equal(1)
		end)
	end)
end
