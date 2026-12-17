--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Accessibility = Loader.load("logic", "Accessibility")
local AccessibilityData = Loader.load("data", "AccessibilityData")

local RARITIES = { "commun", "rare", "epique", "legendaire" }
local STATUSES = { "good", "bad", "warn" }

return function()
	describe("Accessibilité : modes et options", function()
		it("reconnaît les quatre modes daltoniens", function()
			expect(#AccessibilityData.modes).to.equal(4)
			for _, mode in AccessibilityData.modes do
				expect(Accessibility.isMode(mode)).to.equal(true)
			end
			expect(Accessibility.isMode("achromatopsie")).to.equal(false)
			expect(Accessibility.isMode(nil)).to.equal(false)
		end)

		it("passe au mode suivant puis revient au premier", function()
			expect(Accessibility.nextMode("none")).to.equal("protanopia")
			expect(Accessibility.nextMode("tritanopia")).to.equal("none")
			expect(Accessibility.nextMode("inconnu")).to.equal("none")
		end)

		it("donne des noms d'attributs préfixés, ou nil pour une option inconnue", function()
			expect(Accessibility.attributeName("colorblind")).to.equal("Acces_colorblind")
			expect(Accessibility.attributeName("subtitles")).to.equal("Acces_subtitles")
			expect(Accessibility.attributeName("vitesse")).to.equal(nil)
		end)

		it("propose les tailles de texte 0,9 / 1 / 1,15 / 1,3", function()
			local scales = AccessibilityData.textScales
			expect(#scales).to.equal(4)
			expect(scales[1]).to.equal(0.9)
			expect(scales[2]).to.equal(1)
			expect(scales[3]).to.equal(1.15)
			expect(scales[4]).to.equal(1.3)
		end)

		it("ramène une taille de texte à la plus proche autorisée", function()
			expect(Accessibility.textScale(1.2)).to.equal(1.15)
			expect(Accessibility.textScale(0.5)).to.equal(0.9)
			expect(Accessibility.textScale(2)).to.equal(1.3)
			expect(Accessibility.textScale(1)).to.equal(1)
		end)

		it("prend la taille normale pour une taille non numérique", function()
			expect(Accessibility.textScale("grand")).to.equal(1)
			expect(Accessibility.textScale(0 / 0)).to.equal(1)
			expect(Accessibility.textScale(nil)).to.equal(1)
		end)

		it("fait défiler les tailles de texte et boucle sur la plus grande", function()
			expect(Accessibility.nextTextScale(1)).to.equal(1.15)
			expect(Accessibility.nextTextScale(1.3)).to.equal(0.9)
			expect(Accessibility.nextTextScale(0.9)).to.equal(1)
		end)

		it("valide les options : une entrée absente donne les valeurs par défaut", function()
			local options = Accessibility.sanitize(nil)
			expect(options.colorblind).to.equal("none")
			expect(options.textScale).to.equal(1)
			expect(options.reduceMotion).to.equal(false)
			expect(options.subtitles).to.equal(false)
			expect(options.highContrast).to.equal(false)
		end)

		it("remplace un mode daltonien inconnu par « none »", function()
			expect(Accessibility.sanitize({ colorblind = "vert fluo" }).colorblind).to.equal("none")
			expect(Accessibility.sanitize({ colorblind = "tritanopia" }).colorblind).to.equal(
				"tritanopia"
			)
		end)

		it("ne prend que de vrais booléens pour les bascules", function()
			local options = Accessibility.sanitize({ reduceMotion = "oui", subtitles = true })
			expect(options.reduceMotion).to.equal(false)
			expect(options.subtitles).to.equal(true)
		end)
	end)

	describe("Accessibility : simulation et écart perceptuel", function()
		it("ne change pas la couleur en mode « none »", function()
			local out = Accessibility.simulate({ 200, 30, 90 }, "none")
			expect(out[1]).to.equal(200)
			expect(out[2]).to.equal(30)
			expect(out[3]).to.equal(90)
		end)

		it("garde le gris neutre en gris sous chaque mode", function()
			for _, mode in { "protanopia", "deuteranopia", "tritanopia" } do
				local out = Accessibility.simulate({ 128, 128, 128 }, mode)
				expect(math.abs(out[1] - out[2])).to.be.near(0, 0.01)
				expect(math.abs(out[2] - out[3])).to.be.near(0, 0.01)
				expect(out[1]).to.be.near(128, 0.5)
			end
		end)

		it("modifie le rouge vif en protanopie", function()
			local out = Accessibility.simulate({ 255, 0, 0 }, "protanopia")
			expect(math.abs(out[1] - 255) + math.abs(out[2])).to.be.greaterThan(10)
		end)

		it("écarte les composantes simulées dans l'intervalle 0 à 255", function()
			for _, mode in { "protanopia", "deuteranopia", "tritanopia" } do
				local out = Accessibility.simulate({ 0, 255, 0 }, mode)
				for _, value in out do
					expect(value).to.be.greaterThan(-0.001)
					expect(value).to.be.lessThan(255.001)
				end
			end
		end)

		it("donne un écart nul entre deux couleurs identiques", function()
			expect(Accessibility.deltaE({ 88, 128, 70 }, { 88, 128, 70 })).to.be.near(0, 0.000001)
		end)

		it("donne environ 100 entre le noir et le blanc", function()
			expect(Accessibility.deltaE({ 0, 0, 0 }, { 255, 255, 255 })).to.be.near(100, 0.5)
		end)

		it("est symétrique", function()
			local ab = Accessibility.deltaE({ 44, 98, 168 }, { 196, 116, 32 })
			local ba = Accessibility.deltaE({ 196, 116, 32 }, { 44, 98, 168 })
			expect(ab).to.be.near(ba, 0.000001)
		end)

		it("donne un écart infini pour une seule couleur, sans paire à comparer", function()
			expect(Accessibility.minDistance({ { 1, 2, 3 } }, "none")).to.be.greaterThan(1000000)
		end)
	end)

	describe("Accessibility : palettes de substitution", function()
		it("fournit une palette complète pour chaque mode", function()
			for _, mode in AccessibilityData.modes do
				local palette = Accessibility.palette(mode)
				for _, rarity in RARITIES do
					expect(palette.rarity[rarity]).to.be.ok()
				end
				for _, status in STATUSES do
					expect(palette.status[status]).to.be.ok()
				end
			end
		end)

		it("ne contient que des composantes entières entre 0 et 255", function()
			for _, mode in AccessibilityData.modes do
				local palette = Accessibility.palette(mode)
				for _, color in palette.rarity do
					expect(#color).to.equal(3)
					for _, value in color do
						expect(value).to.equal(math.floor(value))
						expect(value).to.be.greaterThan(-1)
						expect(value).to.be.lessThan(256)
					end
				end
			end
		end)

		it(
			"garde deux couleurs de rareté distinctes après simulation, dans chaque mode",
			function()
				for _, mode in AccessibilityData.modes do
					local colors = {}
					for _, rarity in RARITIES do
						table.insert(colors, Accessibility.palette(mode).rarity[rarity])
					end
					local separation = Accessibility.minDistance(colors, mode)
					expect(separation).to.be.greaterThan(AccessibilityData.minDeltaE - 0.000001)
				end
			end
		)

		it("garde les trois statuts distincts après simulation, dans chaque mode", function()
			for _, mode in AccessibilityData.modes do
				local colors = {}
				for _, status in STATUSES do
					table.insert(colors, Accessibility.palette(mode).status[status])
				end
				local separation = Accessibility.minDistance(colors, mode)
				expect(separation).to.be.greaterThan(AccessibilityData.minDeltaE - 0.000001)
			end
		end)

		it("donne un écart de séparation qui atteint le seuil dans tous les modes", function()
			for _, mode in AccessibilityData.modes do
				expect(Accessibility.paletteSeparation(mode)).to.be.greaterThan(
					AccessibilityData.minDeltaE - 0.000001
				)
			end
		end)

		it("confond rare et épique sans palette de substitution (témoin)", function()
			-- Sans remplacement, le bleu rare et le violet épique se rapprochent fortement en deutéranopie.
			local normal = AccessibilityData.palettes.none.rarity
			local confused =
				Accessibility.minDistance({ normal.rare, normal.epique }, "deuteranopia")
			expect(confused).to.be.lessThan(AccessibilityData.minDeltaE)
		end)

		it("rend la palette normale pour un mode inconnu", function()
			expect(Accessibility.palette("inconnu")).to.equal(AccessibilityData.palettes.none)
		end)
	end)

	describe("Accessibility : remappage des touches", function()
		it("fournit une touche par défaut à chaque action listée", function()
			for _, action in AccessibilityData.actionOrder do
				expect(AccessibilityData.defaultBindings[action]).to.be.ok()
				expect(AccessibilityData.actionLabels[action]).to.be.ok()
			end
		end)

		it("n'a aucune touche en double dans les touches par défaut", function()
			local seen = {}
			local duplicate = false
			for _, key in AccessibilityData.defaultBindings do
				if seen[key] then
					duplicate = true
				end
				seen[key] = true
			end
			expect(duplicate).to.equal(false)
		end)

		it("affecte une touche libre à une action sans modifier la table d'origine", function()
			local map = Accessibility.defaultBindings()
			local updated, conflict = Accessibility.rebind(map, "inventory", "Tab")
			expect(conflict).to.equal(nil)
			expect(updated.inventory).to.equal("Tab")
			expect(map.inventory).to.equal("I")
		end)

		it(
			"signale la réaffectation d'une touche déjà utilisée par une autre action",
			function()
				local map = Accessibility.defaultBindings()
				local updated, conflict = Accessibility.rebind(map, "inventory", "C")
				expect(updated).to.equal(nil)
				expect(conflict).to.equal("character")
			end
		)

		it("accepte de garder la même touche pour la même action", function()
			local updated, conflict =
				Accessibility.rebind(Accessibility.defaultBindings(), "forge", "F")
			expect(conflict).to.equal(nil)
			expect(updated.forge).to.equal("F")
		end)

		it("refuse une action inconnue", function()
			local updated, conflict =
				Accessibility.rebind(Accessibility.defaultBindings(), "voler", "V")
			expect(updated).to.equal(nil)
			expect(conflict).to.equal(nil)
		end)

		it("refuse une touche vide ou contenant des espaces et symboles", function()
			local map = Accessibility.defaultBindings()
			expect(Accessibility.rebind(map, "inventory", "")).to.equal(nil)
			expect(Accessibility.rebind(map, "inventory", "Left Shift")).to.equal(nil)
			expect(Accessibility.rebind(map, "inventory", "@")).to.equal(nil)
			expect(Accessibility.rebind(map, "inventory", 5 :: any)).to.equal(nil)
		end)

		it(
			"valide les touches sauvegardées et garde la touche par défaut en cas de conflit",
			function()
				local bindings =
					Accessibility.bindings({ inventory = "K", classes = "Tab", vitesse = "V" })
				-- « K » appartient à classes : inventaire garde son I, classes passe sur Tab.
				expect(bindings.inventory).to.equal("I")
				expect(bindings.classes).to.equal("Tab")
				expect(bindings.vitesse).to.equal(nil)
			end
		)

		it("rend les touches par défaut quand rien n'est sauvegardé", function()
			local bindings = Accessibility.bindings(nil)
			expect(bindings.dodge).to.equal("LeftControl")
			expect(bindings.skill1).to.equal("One")
		end)
	end)
end
