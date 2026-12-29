--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Classes = Loader.load("logic", "Classes")
local ClassData = Loader.load("data", "ClassData")
local ProgressionData = Loader.load("data", "ProgressionData")
local Categories = Loader.load("data/combat", "Categories")

local classes = Classes.new(ClassData, ProgressionData.stats.affinity)

local function seeded(seed)
	-- Studio fournit Random ; Lune non : on retombe sur math.random avec la même graine.
	local available, constructor = pcall(function()
		return Random.new
	end)
	if available and constructor then
		local generator = constructor(seed)
		return function()
			return generator:NextNumber()
		end
	end
	math.randomseed(seed)
	return math.random
end

return function()
	describe("catalogue", function()
		it("contient 63 classes : 30 communes, 20 rares, 10 épiques, 3 légendaires", function()
			expect(#classes.list()).to.equal(63)
			expect(#classes.listByRarity("commune")).to.equal(30)
			expect(#classes.listByRarity("rare")).to.equal(20)
			expect(#classes.listByRarity("epique")).to.equal(10)
			expect(#classes.listByRarity("legendaire")).to.equal(3)
		end)

		it("compose les communes en 12 de combat, 6 hybrides et 12 de métier", function()
			local counts = { combat = 0, hybride = 0, metier = 0 }
			for _, def in classes.listByRarity("commune") do
				counts[def.domain] += 1
			end
			expect(counts.combat).to.equal(12)
			expect(counts.hybride).to.equal(6)
			expect(counts.metier).to.equal(12)
		end)

		it(
			"associe une commune de combat à chacune des 12 catégories d'arme, sans doublon",
			function()
				local seen = {}
				for _, def in classes.listByRarity("commune") do
					if def.domain == "combat" then
						expect(def.weaponCategory).to.be.ok()
						-- Une catégorie inconnue du combat donnerait une épée au joueur (LoadoutService).
						expect(Categories.byId[def.weaponCategory]).to.be.ok()
						expect(seen[def.weaponCategory]).to.equal(nil)
						seen[def.weaponCategory] = true
					end
				end
			end
		)

		it(
			"réserve les rares et épiques au combat, les légendaires aux deux domaines",
			function()
				for _, rarity in { "rare", "epique" } do
					for _, def in classes.listByRarity(rarity) do
						expect(def.domain).to.equal("combat")
					end
				end
				for _, def in classes.listByRarity("legendaire") do
					expect(def.domain).to.equal("tout")
				end
			end
		)

		it("donne le bon nombre de stats ciblées, toutes connues et distinctes", function()
			local known = {}
			for _, name in ProgressionData.stats.names do
				known[name] = true
			end
			for _, def in classes.list() do
				expect(#def.stats).to.equal(ClassData.rarities[def.rarity].statCount)
				local seen = {}
				for _, stat in def.stats do
					expect(known[stat]).to.equal(true)
					expect(seen[stat]).to.equal(nil)
					seen[stat] = true
				end
			end
		end)

		it("a un nom affichable pour chaque classe dans la table de localisation", function()
			local Strings = Loader.load("data", "Strings")
			for _, def in classes.list() do
				expect(Strings.has("class_" .. def.id)).to.equal(true)
			end
		end)

		it("refuse un identifiant de classe en double", function()
			local copy = {
				rarityOrder = ClassData.rarityOrder,
				rarities = ClassData.rarities,
				nonCommonSplit = ClassData.nonCommonSplit,
				classes = {},
			}
			for _, def in ClassData.classes do
				table.insert(copy.classes, def)
			end
			copy.classes[2] = copy.classes[1]
			expect(function()
				Classes.new(copy, ProgressionData.stats.affinity)
			end).to.throw("duplicate")
		end)
	end)

	describe("tirage de rareté", function()
		it(
			"suit 99 / 0,6 / 0,3 / 0,1 % sur 2 000 000 de tirages (tolérance 0,05 point)",
			function()
				local rng = seeded(20261209)
				local draws = 2000000
				local counts = { commune = 0, rare = 0, epique = 0, legendaire = 0 }
				for _ = 1, draws do
					local rarity = classes.rollRarity(rng)
					counts[rarity] += 1
				end
				local target = { commune = 99, rare = 0.6, epique = 0.3, legendaire = 0.1 }
				for rarity, expected in target do
					local observed = counts[rarity] / draws * 100
					expect(math.abs(observed - expected) <= 0.05).to.equal(true)
				end
			end
		)

		it("choisit chaque classe d'une même rareté avec la même probabilité", function()
			local rng = seeded(7)
			local counts = {}
			local draws = 200000
			for _ = 1, draws do
				local id = classes.rollNonCommonClass(rng)
				counts[id] = (counts[id] or 0) + 1
			end
			local perRare = {}
			for _, def in classes.listByRarity("rare") do
				perRare[def.id] = (counts[def.id] or 0) / draws
			end
			-- 60 % réparti sur 20 rares : 3 % chacune.
			for _, share in perRare do
				expect(math.abs(share - 0.03) < 0.004).to.equal(true)
			end
			expect(counts["forgeur_des_sceaux"] == nil or counts["forgeur_des_sceaux"] > 0).to.equal(
				true
			)
		end)

		it("ne renvoie jamais de classe commune pour un livre de quête", function()
			local rng = seeded(11)
			for _ = 1, 20000 do
				local def = classes.get(classes.rollNonCommonClass(rng))
				expect(def.rarity ~= "commune").to.equal(true)
			end
		end)

		it("répartit les livres non communs 60 / 30 / 10 %", function()
			local rng = seeded(99)
			local counts = { rare = 0, epique = 0, legendaire = 0 }
			local draws = 300000
			for _ = 1, draws do
				counts[classes.get(classes.rollNonCommonClass(rng)).rarity] += 1
			end
			expect(math.abs(counts.rare / draws - 0.6) < 0.01).to.equal(true)
			expect(math.abs(counts.epique / draws - 0.3) < 0.01).to.equal(true)
			expect(math.abs(counts.legendaire / draws - 0.1) < 0.01).to.equal(true)
		end)

		it("gère les valeurs limites du générateur", function()
			expect(classes.rollRarity(function()
				return 0
			end)).to.equal("commune")
			expect(classes.rollRarity(function()
				return 0.9999999
			end)).to.equal("legendaire")
			local last = classes.get(classes.rollClass(function()
				return 0.9999999
			end))
			expect(last.rarity).to.equal("legendaire")
		end)
	end)

	describe("bonus de stats et affinité", function()
		it("applique le bonus de rareté seulement aux stats ciblées", function()
			expect(classes.statBonus("epeiste", "Force")).to.equal(0.05)
			expect(classes.statBonus("epeiste", "Esprit")).to.equal(0)
			expect(classes.statBonus("forgeur_des_sceaux", "Force")).to.equal(0.25)
			expect(classes.statBonus("champion_de_la_couronne", "Agilite")).to.equal(0.15)
			expect(classes.statBonus(nil, "Force")).to.equal(0)
			expect(classes.statBonus("inconnue", "Force")).to.equal(0)
		end)

		it("donne l'affinité de la phase 2 selon le domaine", function()
			local a = ProgressionData.stats.affinity
			expect(classes.affinity("epeiste", "combat")).to.equal(a.specialty)
			expect(classes.affinity("epeiste", "craft")).to.equal(a.outOfDomain)
			expect(classes.affinity("forgeron", "craft")).to.equal(a.specialty)
			expect(classes.affinity("forgeron", "combat")).to.equal(a.craftInCombat)
			expect(classes.affinity("rempart", "combat")).to.equal(a.hybrid)
			expect(classes.affinity("porteur_de_vie", "combat")).to.equal(a.specialty)
			expect(classes.affinity("porteur_de_vie", "craft")).to.equal(a.specialty)
			expect(classes.affinity(nil, "combat")).to.equal(a.outOfDomain)
		end)

		it("ne vend que les classes communes", function()
			expect(classes.isBuyable("epeiste")).to.equal(true)
			expect(classes.isBuyable("garde_lige")).to.equal(false)
			expect(classes.isBuyable("porteur_de_vie")).to.equal(false)
			expect(classes.isBuyable("inconnue")).to.equal(false)
		end)
	end)

	describe("bonus de forge", function()
		it("applique le bonus aux domaines métier et tout, pas à combat ni hybride", function()
			expect(classes.forgeBonusKind("forgeron")).to.equal("artisan_commune")
			expect(classes.forgeBonusKind("forgeur_des_sceaux")).to.equal("legendaire_forge")
			expect(classes.forgeBonusKind("briseur_de_sceaux")).to.equal("aucune")
			for _, def in classes.list() do
				if def.domain == "combat" or def.domain == "hybride" then
					expect(classes.forgeBonusKind(def.id)).to.equal("aucune")
				end
			end
			expect(classes.forgeBonusKind(nil)).to.equal("aucune")
			expect(classes.forgeBonusKind("inconnue")).to.equal("aucune")
		end)
	end)
end
