--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DamageNumbers = Loader.load("logic", "DamageNumbers")

local function entry(amount, kind, at, seed)
	return { amount = amount, kind = kind, at = at, seed = seed }
end

return function()
	describe("formatage", function()
		it("affiche les petits nombres tels quels", function()
			expect(DamageNumbers.format(0)).to.equal("0")
			expect(DamageNumbers.format(7)).to.equal("7")
			expect(DamageNumbers.format(999)).to.equal("999")
		end)

		it("arrondit au plus proche avant d'afficher", function()
			expect(DamageNumbers.format(41.4)).to.equal("41")
			expect(DamageNumbers.format(41.5)).to.equal("42")
		end)

		it("passe en milliers avec une décimale : 1 234 devient 1.2k", function()
			expect(DamageNumbers.format(1234)).to.equal("1.2k")
			expect(DamageNumbers.format(1000)).to.equal("1.0k")
		end)

		it("ne produit jamais « 1000.0k » : 999 950 devient 1.0M", function()
			expect(DamageNumbers.format(999950)).to.equal("1.0M")
			expect(DamageNumbers.format(999940)).to.equal("999.9k")
		end)

		it("passe en millions à partir d'un million : 1 200 000 devient 1.2M", function()
			expect(DamageNumbers.format(1200000)).to.equal("1.2M")
			expect(DamageNumbers.format(1000000)).to.equal("1.0M")
		end)

		it("les valeurs négatives, nulles ou NaN s'affichent 0", function()
			expect(DamageNumbers.format(-5)).to.equal("0")
			expect(DamageNumbers.format(0 / 0)).to.equal("0")
			expect(DamageNumbers.format(-math.huge)).to.equal("0")
		end)

		it("l'infini est plafonné et reste affichable", function()
			local text = DamageNumbers.format(math.huge)
			expect(string.sub(text, -1)).to.equal("M")
		end)
	end)

	describe("couleur", function()
		it("chaque type a une couleur RVB à trois composantes", function()
			for _, kind in { "physical", "magic", "critical", "heal", "taken" } do
				local rgb = DamageNumbers.color(kind)
				expect(#rgb).to.equal(3)
				expect(rgb[1] >= 0 and rgb[1] <= 255).to.equal(true)
			end
		end)

		it("un type inconnu prend la couleur physique", function()
			expect(DamageNumbers.color("bizarre")[1]).to.equal(DamageNumbers.color("physical")[1])
			expect(DamageNumbers.color(nil)[2]).to.equal(DamageNumbers.color("physical")[2])
		end)

		it("le critique a une couleur distincte du physique", function()
			expect(DamageNumbers.color("critical")[3]).to.never.equal(
				DamageNumbers.color("physical")[3]
			)
		end)

		it("renvoie une copie modifiable sans toucher à la table partagée", function()
			local rgb = DamageNumbers.color("heal")
			rgb[1] = 0
			expect(DamageNumbers.color("heal")[1]).to.equal(120)
		end)
	end)

	describe("taille", function()
		it("grandit avec la part de vie infligée", function()
			local small = DamageNumbers.textSize(5, 100, false)
			local large = DamageNumbers.textSize(60, 100, false)
			expect(large > small).to.equal(true)
		end)

		it("reste entre la taille minimale et la taille maximale", function()
			expect(DamageNumbers.textSize(0, 100, false)).to.equal(16)
			expect(DamageNumbers.textSize(1000000, 100, false)).to.equal(34)
		end)

		it("un critique gagne un bonus de taille", function()
			expect(DamageNumbers.textSize(50, 100, true) > DamageNumbers.textSize(50, 100, false)).to.equal(
				true
			)
		end)

		it("sans points de vie fiables, la taille minimale est utilisée", function()
			expect(DamageNumbers.textSize(50, 0, false)).to.equal(16)
			expect(DamageNumbers.textSize(50, -4, false)).to.equal(16)
			expect(DamageNumbers.textSize(50, 0 / 0, false)).to.equal(16)
		end)
	end)

	describe("trajectoire", function()
		it("la graine donne toujours le même nombre dans [0, 1)", function()
			expect(DamageNumbers.unit(42)).to.equal(DamageNumbers.unit(42))
			for seed = -50, 200 do
				local value = DamageNumbers.unit(seed)
				expect(value >= 0 and value < 1).to.equal(true)
			end
		end)

		it("des graines différentes donnent des dérives différentes", function()
			local a = DamageNumbers.offset(0.5, 1)
			local b = DamageNumbers.offset(0.5, 2)
			expect(a).to.never.equal(b)
		end)

		it("une graine absente ou invalide ne casse rien", function()
			expect(DamageNumbers.unit(nil) >= 0).to.equal(true)
			expect(DamageNumbers.unit(0 / 0) >= 0).to.equal(true)
			expect(DamageNumbers.unit(math.huge) >= 0).to.equal(true)
		end)

		it("le chiffre part de zéro et monte jusqu'à la hauteur prévue", function()
			local dx, dy, alpha = DamageNumbers.offset(0, 7)
			expect(dy).to.equal(0)
			expect(dx).to.equal(0)
			expect(alpha).to.equal(1)
			local _, top = DamageNumbers.offset(1, 7)
			expect(top > 2.5 and top < 2.7).to.equal(true)
		end)

		it("la montée ralentit en fin de course", function()
			local _, early = DamageNumbers.offset(0.2, 3)
			local _, mid = DamageNumbers.offset(0.4, 3)
			local _, late = DamageNumbers.offset(0.6, 3)
			expect(mid - early > late - mid).to.equal(true)
		end)

		it("le chiffre s'efface après la fraction de vie prévue", function()
			local _, _, alpha = DamageNumbers.offset(0.8, 9)
			expect(alpha < 1).to.equal(true)
			expect(alpha > 0).to.equal(true)
			local _, _, gone = DamageNumbers.offset(1, 9)
			expect(gone).to.equal(0)
		end)

		it("une progression hors bornes reste dans les bornes", function()
			local _, dy, alpha = DamageNumbers.offset(5, 1)
			expect(alpha).to.equal(0)
			expect(dy > 2.5).to.equal(true)
			local _, dy0, alpha0 = DamageNumbers.offset(-3, 1)
			expect(alpha0).to.equal(1)
			expect(dy0).to.equal(0)
		end)
	end)

	describe("regroupement", function()
		it("fusionne les petits nombres du même type dans la fenêtre", function()
			local grouped = DamageNumbers.group({
				entry(3, "physical", 0),
				entry(4, "physical", 0.1),
				entry(5, "physical", 0.2),
			})
			expect(#grouped).to.equal(1)
			expect(grouped[1].amount).to.equal(12)
			expect(grouped[1].count).to.equal(3)
		end)

		it("ne fusionne pas au-delà de la fenêtre de 0,25 s", function()
			local grouped = DamageNumbers.group({
				entry(3, "physical", 0),
				entry(4, "physical", 0.3),
			})
			expect(#grouped).to.equal(2)
		end)

		it("ne fusionne pas des types différents", function()
			local grouped = DamageNumbers.group({
				entry(3, "physical", 0),
				entry(4, "magic", 0.05),
			})
			expect(#grouped).to.equal(2)
		end)

		it("laisse passer les gros nombres sans les fusionner", function()
			local grouped = DamageNumbers.group({
				entry(300, "physical", 0),
				entry(400, "physical", 0.05),
			})
			expect(#grouped).to.equal(2)
			expect(grouped[1].amount).to.equal(300)
			expect(grouped[2].amount).to.equal(400)
		end)

		it("ignore les montants invalides et ne modifie pas la liste d'entrée", function()
			local source = {
				entry(3, "physical", 0),
				entry(0 / 0, "physical", 0.05),
				entry(-1, "physical", 0.06),
			}
			local grouped = DamageNumbers.group(source)
			expect(#grouped).to.equal(1)
			expect(#source).to.equal(3)
			expect(source[1].amount).to.equal(3)
		end)

		it("une fusion ne change pas le montant d'origine dans la liste d'entrée", function()
			local source = { entry(2, "heal", 1), entry(2, "heal", 1.1) }
			DamageNumbers.group(source)
			expect(source[1].amount).to.equal(2)
		end)

		it("une liste vide reste vide", function()
			expect(#DamageNumbers.group({})).to.equal(0)
		end)
	end)

	describe("plafond de nombres affichés", function()
		it("garde les 12 plus gros par défaut", function()
			local list = {}
			for index = 1, 20 do
				table.insert(list, entry(index, "physical", index))
			end
			local kept = DamageNumbers.cap(list)
			expect(#kept).to.equal(12)
			for _, item in kept do
				expect(item.amount > 8).to.equal(true)
			end
		end)

		it("conserve l'ordre d'origine des nombres gardés", function()
			local list =
				{ entry(50, "physical", 0), entry(10, "physical", 1), entry(90, "physical", 2) }
			local kept = DamageNumbers.cap(list, 2)
			expect(kept[1].amount).to.equal(50)
			expect(kept[2].amount).to.equal(90)
		end)

		it("une liste déjà sous la limite est renvoyée telle quelle", function()
			local list = { entry(1, "physical", 0), entry(2, "physical", 1) }
			expect(#DamageNumbers.cap(list)).to.equal(2)
		end)

		it("à égalité de montant, le premier arrivé est gardé", function()
			local list =
				{ entry(5, "physical", 0), entry(5, "physical", 1), entry(5, "physical", 2) }
			local kept = DamageNumbers.cap(list, 2)
			expect(kept[1].at).to.equal(0)
			expect(kept[2].at).to.equal(1)
		end)

		it("une limite inférieure à 1 ne garde rien", function()
			expect(#DamageNumbers.cap({ entry(5, "physical", 0) }, 0)).to.equal(0)
		end)

		it("un montant invalide ne fausse pas le classement", function()
			local list = { entry(0 / 0, "physical", 0), entry(4, "physical", 1) }
			local kept = DamageNumbers.cap(list, 1)
			expect(kept[1].amount).to.equal(4)
		end)

		it("la limite par défaut est exposée", function()
			expect(DamageNumbers.MAX_VISIBLE).to.equal(12)
		end)
	end)
end
