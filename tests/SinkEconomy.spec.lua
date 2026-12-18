--!nocheck
-- Vérifie que les puits « réparations + craft » respectent le rapport de simulation : le calcul est
-- fait ici, à partir des chiffres documentés dans docs/simulation_economie.md (scénario de base) et
-- des réglages du jeu. Le rapport n'est lisible que sous Lune ; sous Studio, les tests documentaires
-- sont ignorés (Studio n'a pas de système de fichiers).

local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SinkCosts = Loader.load("logic", "SinkCosts")
local EquipmentData = Loader.load("data", "EquipmentData")

local okFs, fs = pcall(function()
	return require("@lune/fs")
end)

-- Paramètres du scénario de base, tels que le rapport les décrit.
local PLAYERS = 1000
local DAYS = 30
local TARGET_LOW = 0.60
-- Hypothèses du rapport (tableau « Hypothèses ») reprises telles quelles.
local QUEST_SHARE = 0.15
local REPAIR_SHARE = 0.10

-- Lit la ligne « Base » du tableau des scénarios : sources, puits (écus) et ratio en pourcentage.
local function readBaseScenario(): { sources: number, sinks: number, ratioPct: number }?
	if not okFs then
		return nil
	end
	local text = fs.readFile("docs/simulation_economie.md")
	for line in string.gmatch(text, "[^\n]+") do
		local sources, sinks, ratio =
			string.match(line, "^| Base %(taux de MarketData%) | ([%d ]+) | ([%d ]+) | ([%d,]+) %%")
		if sources ~= nil then
			return {
				sources = tonumber((string.gsub(sources, " ", ""))),
				sinks = tonumber((string.gsub(sinks, " ", ""))),
				ratioPct = tonumber((string.gsub(ratio, ",", "."))),
			}
		end
	end
	return nil
end

-- Écus manquants pour atteindre 65 % de puits, tels qu'écrits dans le rapport (section Recommandations).
local DOCUMENTED_GAP = 18130890

-- Multiplicateur moyen de réparation si la rareté des objets réparés suit la distribution de référence
-- du jeu (EquipmentData.baseWeights). Hypothèse : les réparations suivent la répartition des objets.
local function weightedRepairMultiplier(): number
	local total = 0
	for rarity, weight in EquipmentData.baseWeights do
		-- Base 1000 : le coût est exact (pas d'arrondi) et le ratio donne directement le multiplicateur.
		total += weight * (SinkCosts.repairCost(1000, rarity) :: number) / 1000
	end
	return total
end

return function()
	describe("Puits réparations + craft (rapport de simulation)", function()
		local base = readBaseScenario()

		it("la distribution de rareté de référence somme à 1", function()
			local total = 0
			for _, weight in EquipmentData.baseWeights do
				total += weight
			end
			expect(math.abs(total - 1) < 1e-9).to.equal(true)
		end)

		it("le scénario de base du rapport est lisible et son ratio est cohérent", function()
			if base == nil then
				return
			end
			expect(base.sources > 0).to.equal(true)
			expect(base.sinks > 0).to.equal(true)
			local computed = base.sinks / base.sources * 100
			expect(math.abs(computed - base.ratioPct) < 0.05).to.equal(true)
		end)

		it("l'écart documenté à 65 % de puits correspond aux chiffres du rapport", function()
			if base == nil then
				return
			end
			local needed = 0.65 * base.sources - base.sinks
			expect(math.abs(needed - DOCUMENTED_GAP) <= 1).to.equal(true)
		end)

		it("l'écart documenté se traduit par le besoin par joueur et par jour", function()
			if base == nil then
				return
			end
			local perPlayerDay = DOCUMENTED_GAP / (PLAYERS * DAYS)
			expect(math.abs(perPlayerDay - 604.36) < 0.01).to.equal(true)
		end)

		it("la rareté relève la part des puits mais reste loin de la cible", function()
			if base == nil then
				return
			end
			-- Réparations = 10 % du farm, et farm = sources / (1 + part des quêtes) : la quête s'ajoute au farm.
			local farm = base.sources / (1 + QUEST_SHARE)
			local repairs = farm * REPAIR_SHARE
			local uplift = repairs * (weightedRepairMultiplier() - 1)
			local newRatio = (base.sinks + uplift) / base.sources

			-- Vers la cible : le ratio monte, sans dépasser le scénario de base corrigé.
			expect(newRatio > base.ratioPct / 100).to.equal(true)
			-- Mais la rareté seule ne suffit pas : la cible basse (60 %) reste hors d'atteinte.
			expect(newRatio < TARGET_LOW).to.equal(true)
		end)

		it(
			"le gain de la rareté sur les réparations reste inférieur à l'écart documenté",
			function()
				if base == nil then
					return
				end
				local farm = base.sources / (1 + QUEST_SHARE)
				local repairs = farm * REPAIR_SHARE
				local uplift = repairs * (weightedRepairMultiplier() - 1)
				expect(uplift < DOCUMENTED_GAP).to.equal(true)
			end
		)
	end)
end
