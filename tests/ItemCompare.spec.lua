--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ItemCompare = Loader.load("logic", "ItemCompare")
local ItemStats = Loader.load("logic", "ItemStats")
local ArmorData = Loader.load("data", "ArmorData")

local function weapon(id, extra)
	local descriptor = { kind = "weapon", id = id }
	for key, value in extra or {} do
		descriptor[key] = value
	end
	return descriptor
end

local function armor(id, extra)
	local descriptor = { kind = "armor", id = id }
	for key, value in extra or {} do
		descriptor[key] = value
	end
	return descriptor
end

local function findLine(result, stat)
	for _, line in result.lines do
		if line.stat == stat then
			return line
		end
	end
	return nil
end

local function mustDiff(equipped, candidate, level)
	local result, reason = ItemCompare.diff(equipped, candidate, level)
	if result == nil then
		error("diff a refusé l'objet : " .. tostring(reason))
	end
	return result
end

return function()
	describe("ItemCompare : résolution des objets", function()
		it("résout une arme de départ avec son niveau et son modèle", function()
			local item = ItemCompare.resolve(weapon("epees_001"))
			expect(item.kind).to.equal("weapon")
			expect(item.itemLevel).to.equal(1)
			expect(item.rarity).to.equal("commun")
			expect(item.variant).to.equal(1)
			expect(item.category).to.equal("epees")
		end)
		it("lit le numéro du modèle dans les armes du catalogue", function()
			local item = ItemCompare.resolve(weapon("epe_26"))
			expect(item.variant).to.equal(26)
			expect(item.itemLevel).to.equal(26)
			expect(item.rarity).to.equal("legendaire")
		end)
		it("résout une pièce d'armure avec sa tenue", function()
			local piece = ArmorData.byId["armure_tissu_casque_01"]
			local item = ItemCompare.resolve(armor("armure_tissu_casque_01"))
			expect(item.kind).to.equal("armor")
			expect(item.itemLevel).to.equal(piece.level)
			expect(item.setId).to.equal(piece.setId)
			expect(item.setName).to.equal(piece.setName)
			expect(item.category).to.equal(nil)
		end)
		it("refuse un identifiant inconnu", function()
			local item, reason = ItemCompare.resolve(weapon("inconnue_999"))
			expect(item).to.equal(nil)
			expect(reason).to.equal("unknown_item")
		end)
		it("refuse un genre d'objet inconnu", function()
			local _, reason = ItemCompare.resolve({ kind = "potion", id = "epees_001" })
			expect(reason).to.equal("invalid_kind")
		end)
		it("refuse une description qui n'est pas une table", function()
			local _, reason = ItemCompare.resolve("epees_001")
			expect(reason).to.equal("invalid_item")
		end)
		it("refuse un niveau d'objet nul ou négatif", function()
			local _, reason = ItemCompare.resolve(weapon("epees_001", { itemLevel = 0 }))
			expect(reason).to.equal("invalid_level")
		end)
		it("refuse une rareté absente des données", function()
			local _, reason = ItemCompare.resolve(weapon("epees_001", { rarity = "mythique" }))
			expect(reason).to.equal("invalid_rarity")
		end)
	end)

	describe("ItemCompare : verdicts", function()
		it("donne un objet équivalent quand il n'y a rien des deux côtés", function()
			local result = mustDiff(nil, nil, 10)
			expect(result.verdict).to.equal("équivalent")
			expect(#result.lines).to.equal(0)
		end)
		it("compare un emplacement vide à un objet : meilleur, sans pourcentage", function()
			local result = mustDiff(nil, weapon("epees_001"), 10)
			expect(result.verdict).to.equal("meilleur")
			local power = findLine(result, "Puissance")
			expect(power.from).to.equal(0)
			expect(power.pct).to.equal(nil)
		end)
		it("compare un retrait à un objet porté : inférieur", function()
			local result = mustDiff(weapon("epees_001"), nil, 10)
			expect(result.verdict).to.equal("inférieur")
			expect(findLine(result, "Puissance").to).to.equal(0)
		end)
		it("donne équivalent pour deux objets identiques", function()
			local result = mustDiff(weapon("epe_12"), weapon("epe_12"), 30)
			expect(result.verdict).to.equal("équivalent")
			expect(result.score).to.equal(0)
		end)
		it("juge meilleur un objet de niveau supérieur de même catégorie", function()
			local result = mustDiff(weapon("epees_001"), weapon("epe_20"), 30)
			expect(result.verdict).to.equal("meilleur")
			expect(findLine(result, "Puissance").delta > 0).to.equal(true)
			expect(result.score > 0).to.equal(true)
		end)
		it("juge inférieur un objet plus faible", function()
			local result = mustDiff(weapon("epe_20"), weapon("epees_001"), 30)
			expect(result.verdict).to.equal("inférieur")
			expect(result.score < 0).to.equal(true)
		end)
		it("juge mixte quand le niveau monte mais la puissance baisse", function()
			-- Niveau 11 d'un modèle 1 : moins puissant qu'un niveau 10 d'un modèle 26 (bonus +25 %).
			local equipped = weapon("epe_26", { itemLevel = 10, rarity = "commun" })
			local candidate = weapon("epees_001", { itemLevel = 11, rarity = "commun" })
			local result = mustDiff(equipped, candidate, 20)
			expect(result.verdict).to.equal("mixte")
		end)
		it("donne le même résultat pour les mêmes entrées", function()
			local first = mustDiff(weapon("epees_001"), weapon("epe_05"), 15)
			local second = mustDiff(weapon("epees_001"), weapon("epe_05"), 15)
			expect(first.score).to.equal(second.score)
			expect(first.verdict).to.equal(second.verdict)
		end)
	end)

	describe("ItemCompare : lignes et niveau du joueur", function()
		it("garde un ordre de stats stable : Puissance, Dégâts, Niveau d'objet", function()
			local result = mustDiff(weapon("epees_001"), weapon("epe_05"), 20)
			expect(result.lines[1].stat).to.equal("Puissance")
			expect(result.lines[2].stat).to.equal("Dégâts")
			expect(result.lines[3].stat).to.equal("Niveau d'objet")
		end)
		it("n'ajoute pas de ligne Dégâts pour une armure", function()
			local result =
				mustDiff(armor("armure_tissu_casque_01"), armor("armure_cuir_casque_02"), 30)
			expect(findLine(result, "Dégâts")).to.equal(nil)
			expect(findLine(result, "Puissance") ~= nil).to.equal(true)
		end)
		it("brise le niveau de l'objet à celui du joueur", function()
			-- Deux objets au-dessus du niveau du joueur sont comparés au même niveau bridé.
			local result = mustDiff(
				weapon("epees_001", { itemLevel = 50 }),
				weapon("epees_001", { itemLevel = 80 }),
				10
			)
			expect(findLine(result, "Puissance").delta).to.equal(0)
		end)
		it("calcule la puissance avec ItemStats, sans formule propre", function()
			local result = mustDiff(nil, weapon("epe_05"), 20)
			local expected = ItemStats.effectivePower(5, "commun", 5, 20)
			expect(math.abs(findLine(result, "Puissance").to - expected) < 1e-9).to.equal(true)
		end)
		it("sans niveau de joueur, compare au niveau le plus haut des deux objets", function()
			local result = mustDiff(weapon("epees_001"), weapon("epe_20"))
			local expected = ItemStats.effectivePower(20, "epique", 20, 20)
			expect(math.abs(findLine(result, "Puissance").to - expected) < 1e-9).to.equal(true)
		end)
		it("refuse un niveau de joueur invalide", function()
			local result, reason = ItemCompare.diff(weapon("epees_001"), weapon("epe_01"), 0)
			expect(result).to.equal(nil)
			expect(reason).to.equal("invalid_level")
		end)
		it("propose les écarts de Dégâts sous forme de facteur de dégâts", function()
			local result = mustDiff(weapon("epees_001"), weapon("epe_05"), 20)
			local damage = findLine(result, "Dégâts")
			expect(math.abs(damage.to - ItemStats.damageFactor(5, "commun", 5, 20)) < 1e-9).to.equal(
				true
			)
		end)
	end)

	describe("ItemCompare : tenues et notes", function()
		it("signale un changement de tenue sans le chiffrer", function()
			local result =
				mustDiff(armor("armure_tissu_casque_01"), armor("armure_cuir_casque_01"), 30)
			local set = findLine(result, "Tenue")
			expect(set ~= nil).to.equal(true)
			expect(set.kind).to.equal("text")
			expect(set.pct).to.equal(nil)
		end)
		it("ne signale pas de tenue quand deux pièces appartiennent à la même", function()
			local result =
				mustDiff(armor("armure_tissu_casque_01"), armor("armure_tissu_plastron_01"), 30)
			expect(findLine(result, "Tenue")).to.equal(nil)
		end)
		it("note un passage d'arme à une autre catégorie", function()
			local result = mustDiff(weapon("epees_001"), weapon("haches_001"), 10)
			expect(string.find(result.note, "catégories", 1, true) ~= nil).to.equal(true)
		end)
		it("note un changement de genre d'objet", function()
			local result = mustDiff(weapon("epees_001"), armor("armure_tissu_casque_01"), 30)
			expect(string.find(result.note, "types d'objet", 1, true) ~= nil).to.equal(true)
		end)
		it("note un objet abîmé sans prétendre le chiffrer", function()
			local result =
				mustDiff(weapon("epees_001"), weapon("epees_001", { damaged = true }), 10)
			expect(string.find(result.note, "abîmé", 1, true) ~= nil).to.equal(true)
		end)
		it("n'a pas de note pour deux armes identiques et intactes", function()
			local result = mustDiff(weapon("epees_001"), weapon("epees_001"), 10)
			expect(result.note).to.equal(nil)
		end)
	end)

	describe("ItemCompare : mise en forme", function()
		it("écrit les nombres à la française, avec une virgule", function()
			expect(ItemCompare.formatNumber(12.5)).to.equal("12,5")
			expect(ItemCompare.formatNumber(12)).to.equal("12")
			expect(ItemCompare.formatNumber(1.25, 1)).to.equal("1,3")
		end)
		it("écrit le signe moins en typographie (U+2212)", function()
			expect(ItemCompare.formatNumber(-3)).to.equal("\u{2212}3")
			expect(ItemCompare.formatNumber(0)).to.equal("0")
		end)
		it("formate une hausse en positif avec son pourcentage", function()
			local line =
				{ stat = "Puissance", kind = "number", from = 20, to = 32, delta = 12, pct = 0.6 }
			local out = ItemCompare.format(line)
			expect(out.tone).to.equal("positif")
			expect(out.text).to.equal("Puissance : 20 → 32 (+12, +60 %)")
		end)
		it("formate une baisse en négatif", function()
			local line = {
				stat = "Dégâts",
				kind = "number",
				from = 1.2,
				to = 1.1,
				delta = -0.1,
				pct = -0.08,
			}
			local out = ItemCompare.format(line)
			expect(out.tone).to.equal("negatif")
			expect(string.find(out.text, "\u{2212}8 %", 1, true) ~= nil).to.equal(true)
		end)
		it("formate un écart nul en neutre", function()
			local line =
				{ stat = "Niveau d'objet", kind = "number", from = 10, to = 10, delta = 0, pct = 0 }
			local out = ItemCompare.format(line)
			expect(out.tone).to.equal("neutre")
			expect(out.text).to.equal("Niveau d'objet : 10 → 10 (0, 0 %)")
		end)
		it("formate une ligne de tenue en texte neutre", function()
			local line = { stat = "Tenue", kind = "text", from = "aucune", to = "Tenue de braise" }
			local out = ItemCompare.format(line)
			expect(out.tone).to.equal("neutre")
			expect(out.text).to.equal("Tenue : aucune → Tenue de braise")
		end)
	end)
end
