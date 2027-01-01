--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local NightLights = Loader.load("logic", "NightLights")
local Data = Loader.load("data", "NightLightsData")

local function candidate(x, kind, sticky)
	return { x = x, y = 0, z = 0, kind = kind or "glass", sticky = sticky or false }
end

return function()
	describe("NightLights.steady : rien à relire tant que le niveau ne peut pas bouger", function()
		it("est vrai en plein jour et en pleine nuit, minuit compris", function()
			expect(NightLights.steady(9, 15)).to.equal(true)
			expect(NightLights.steady(19, 3)).to.equal(true)
		end)

		it("est faux dès qu'un fondu est en jeu ou traversé", function()
			for _, hours in
				{ { 17, 17.5 }, { 17.5, 17.6 }, { 17.6, 18 }, { 5, 6.5 }, { 6.5, 8 }, { 3, 12 } }
			do
				expect(NightLights.steady(hours[1], hours[2])).to.equal(false)
			end
			expect(NightLights.steady(0 / 0, 12)).to.equal(false)
		end)

		it("ne dit vrai que si le niveau de chaque tour est resté le même", function()
			for a = 0, 239 do
				for b = 0, 239 do
					if NightLights.steady(a / 10, b / 10) then
						for _, turn in { 0, 0.5, 1 } do
							expect(NightLights.level(a / 10, turn)).to.be.near(
								NightLights.level(b / 10, turn),
								0.001
							)
						end
					end
				end
			end
		end)
	end)

	describe("NightLights.level : fondus du soir et du matin", function()
		it("est éteint en journée, de 7 h jusqu'au couchant", function()
			for _, hour in { 7, 9, 12, 15.6, 16.57, 17.3 } do
				expect(NightLights.level(hour)).to.equal(0)
			end
		end)

		it("est plein de la dernière lueur à 6 h", function()
			for _, hour in { 17.9, 18.5, 20, 23, 0, 3, 5.99 } do
				expect(NightLights.level(hour)).to.equal(1)
			end
		end)

		it("monte progressivement pendant le couchant, sans saut", function()
			local previous = 0
			for step = 0, 100 do
				local value = NightLights.level(17.3 + step * 0.006)
				expect(value >= previous).to.be.ok()
				expect(value - previous < 0.06).to.be.ok()
				previous = value
			end
			expect(NightLights.level(17.6)).to.be.near(0.5, 0.001)
		end)

		it("descend progressivement entre 6 h et 7 h, sans saut", function()
			local previous = 1
			for step = 0, 100 do
				local value = NightLights.level(6 + step * 0.01)
				expect(value <= previous).to.be.ok()
				expect(previous - value < 0.06).to.be.ok()
				previous = value
			end
			expect(NightLights.level(6.5)).to.be.near(0.5, 0.001)
		end)

		it("accepte une heure hors de 0 à 24 ou absurde sans erreur", function()
			expect(NightLights.level(24 + 20)).to.equal(1)
			expect(NightLights.level(0 / 0)).to.equal(0)
			expect(NightLights.level(math.huge)).to.equal(0)
		end)
	end)

	describe("NightLights.level avec un tour : les maisons s'allument une à une", function()
		it("commence et finit dans la fenêtre commune, chaque maison à son moment", function()
			for _, turn in { 0, 0.3, 0.7, 1 } do
				expect(NightLights.level(Data.FADE_IN_START, turn)).to.equal(0)
				expect(NightLights.level(Data.FADE_IN_END, turn)).to.be.near(1, 0.0001)
				expect(NightLights.level(Data.FADE_OUT_START, turn)).to.equal(1)
				expect(NightLights.level(Data.FADE_OUT_END, turn)).to.be.near(0, 0.0001)
			end
			local middle = (Data.FADE_IN_START + Data.FADE_IN_END) / 2
			expect(NightLights.level(middle, 0)).to.equal(1)
			expect(NightLights.level(middle, 1)).to.equal(0)
		end)

		it(
			"donne des tours différents aux neuf bâtiments du Val d'Aube, toujours les mêmes",
			function()
				local seen, count = {}, 0
				for _, name in
					{
						"tour_cloche_-192_7112",
						"auberge_lueur_-316_7134",
						"halle_marche_-122_7022",
						"forge_haldren_-30_7008",
						"maison_colombage_-180_7176",
						"maison_perron_-135_7174",
						"maison_ronde_-57_7087",
						"maison_longere_-48_7132",
						"maison_tisserands_-6_7081",
					}
				do
					local turn = NightLights.turn(name)
					expect(turn >= 0 and turn <= 1).to.equal(true)
					expect(NightLights.turn(name)).to.equal(turn)
					if not seen[turn] then
						seen[turn] = true
						count += 1
					end
				end
				expect(count >= 7).to.equal(true)
			end
		)
	end)

	describe("NightLights.lamp : lampes de la carte", function()
		it(
			"distingue la lanterne d'une porte, la salle de l'auberge et le foyer de la forge",
			function()
				local door = NightLights.lamp(14, 0.9, 190)
				expect(door.indoor).to.equal(false)
				expect(door.fire).to.equal(false)
				local hall = NightLights.lamp(32, 2, 190)
				expect(hall.indoor).to.equal(true)
				expect(hall.fire).to.equal(false)
				expect(hall.range <= Data.LAMP_MAX_RANGE).to.equal(true)
				local hearth = NightLights.lamp(36, 2.6, 140)
				expect(hearth.indoor and hearth.fire).to.equal(true)
			end
		)

		it(
			"vacille sans jamais s'éteindre ni dépasser son éclat ; fixe si mouvements réduits",
			function()
				for step = 0, 400 do
					local value = NightLights.flicker(step * 0.05, 0.4, false)
					expect(value <= 1.0001 and value >= 1 - Data.FLICKER_DEPTH - 0.0001).to.equal(
						true
					)
				end
				expect(NightLights.flicker(1, 0.4, true)).to.equal(
					NightLights.flicker(9, 0.4, true)
				)
			end
		)

		it("naît et meurt en douceur au bord de sa distance", function()
			expect(NightLights.distanceGain(Data.LAMP_MAX_DISTANCE)).to.equal(0)
			expect(NightLights.distanceGain(20)).to.equal(1)
		end)

		it("ne porte jamais plus de deux ombres sur téléphone", function()
			expect(NightLights.maxShadows("bas", false)).to.equal(2)
			expect(NightLights.maxShadows("haut", true)).to.equal(2)
			expect(NightLights.maxShadows("haut", false)).to.equal(3)
		end)
	end)

	describe("NightLights.maxLights : budget de lumières", function()
		it("donne 8 lumières en qualité normale et 4 en qualité basse", function()
			expect(NightLights.maxLights("haut", false)).to.equal(8)
			expect(NightLights.maxLights("moyen", false)).to.equal(8)
			expect(NightLights.maxLights("bas", false)).to.equal(4)
			expect(NightLights.maxLights("tres_bas", false)).to.equal(4)
			expect(NightLights.maxLights("haut", true)).to.equal(4)
			expect(NightLights.maxLights(nil, false)).to.equal(8)
		end)
	end)

	describe("NightLights.classify : reconnaissance des pièces", function()
		it("reconnaît les rôles Glow et Glass posés par le générateur", function()
			expect(NightLights.classify("Glow", "Neon", true, 0, 1)).to.equal("glow")
			expect(NightLights.classify("Glass", "Glass", true, 0.35, 5)).to.equal("glass")
		end)

		it("reconnaît une petite pièce Neon sans rôle, ancrée et opaque", function()
			expect(NightLights.classify(nil, "Neon", true, 0, 2)).to.equal("glow")
		end)

		it(
			"ignore les zones Neon transparentes, grandes ou mobiles, et les autres rôles",
			function()
				expect(NightLights.classify(nil, "Neon", true, 0.8, 2)).to.equal(nil)
				expect(NightLights.classify(nil, "Neon", true, 0, Data.MAX_NEON_VOLUME + 1)).to.equal(
					nil
				)
				expect(NightLights.classify(nil, "Neon", false, 0, 2)).to.equal(nil)
				expect(NightLights.classify("Wall", "Neon", true, 0, 2)).to.equal(nil)
				expect(NightLights.classify(nil, "Plastic", true, 0, 2)).to.equal(nil)
			end
		)

		it("reconnaît les ancêtres d'effets visuels", function()
			expect(NightLights.isTransientName("VfxPool")).to.equal(true)
			expect(NightLights.isTransientName("MondeMeteo")).to.equal(true)
			expect(NightLights.isTransientName("Fontaine")).to.equal(false)
		end)
	end)

	describe(
		"NightLights.exclusion, allowed et dayColor : eau, feux et lanternes de jour",
		function()
			it(
				"reconnaît les plans d'eau et les feux par le nom, sans tenir compte de la casse",
				function()
					expect(NightLights.exclusion("fontaine_statue")).to.equal("water")
					expect(NightLights.exclusion("Puits_pierre")).to.equal("water")
					expect(NightLights.exclusion("brasero")).to.equal("fire")
					expect(NightLights.exclusion("PosteForge")).to.equal("fire")
					expect(NightLights.exclusion("lampadaire_fer")).to.equal(nil)
					expect(NightLights.exclusion("Lanterne")).to.equal(nil)
				end
			)

			it("n'allume pas l'eau comme une fenêtre et laisse les feux hors du cycle", function()
				expect(NightLights.allowed("glass", "water")).to.equal(false)
				expect(NightLights.allowed("glow", "water")).to.equal(true)
				expect(NightLights.allowed("glow", "fire")).to.equal(false)
				expect(NightLights.allowed("glass", "fire")).to.equal(false)
				expect(NightLights.allowed("glass", nil)).to.equal(true)
			end)

			it("assombrit de jour une lanterne Neon, et rien d'autre", function()
				local day = NightLights.dayColor("glow", { 255, 200, 100 }, true)
				expect(day[1]).to.be.near(255 * Data.DAY_GLOW_SHADE, 0.001)
				expect(day[3]).to.be.near(100 * Data.DAY_GLOW_SHADE, 0.001)
				expect(NightLights.dayColor("glow", { 255, 200, 100 }, false)[1]).to.equal(255)
				expect(NightLights.dayColor("glass", { 150, 200, 220 }, true)[1]).to.equal(150)
			end)
		end
	)

	describe("NightLights.color et transparency", function()
		it("ne change rien à niveau 0", function()
			local base = { 120, 100, 80 }
			local out = NightLights.color("glow", base, 0)
			for i = 1, 3 do
				expect(out[i]).to.equal(base[i])
			end
			expect(NightLights.transparency("glass", 0.35, 0)).to.equal(0.35)
		end)

		it(
			"tire vers la teinte chaude à pleine nuit : rouge dominant, bleu le plus faible",
			function()
				for _, kind in { "glow", "glass" } do
					local out = NightLights.color(kind, { 150, 200, 220 }, 1)
					expect(out[1] > out[3]).to.be.ok()
					expect(out[1] >= out[2]).to.be.ok()
				end
			end
		)

		it("rend la vitre plus transparente la nuit, sans toucher les lanternes", function()
			expect(NightLights.transparency("glass", 0.35, 1)).to.be.near(
				Data.GLASS_NIGHT_TRANSPARENCY,
				0.0001
			)
			expect(NightLights.transparency("glass", 0.1, 1)).to.equal(0.1)
			expect(NightLights.transparency("glow", 0.3, 1)).to.equal(0.3)
		end)

		it("passe en Neon au-dessus du seuil et la luminosité suit le niveau", function()
			expect(NightLights.useNeon(0)).to.equal(false)
			expect(NightLights.useNeon(0.5)).to.equal(true)
			expect(NightLights.brightness(0)).to.equal(0)
			expect(NightLights.brightness(1)).to.equal(Data.LIGHT_BRIGHTNESS)
		end)
	end)

	describe("NightLights.pick : lumières autour du joueur", function()
		it("ne dépasse jamais la limite, même avec beaucoup de candidats", function()
			local list = {}
			for i = 1, 100 do
				table.insert(list, candidate(i * 20, "glow"))
			end
			expect(#NightLights.pick(list, { 0, 0, 0 }, 8, 5000, 10)).to.equal(8)
			expect(#NightLights.pick(list, { 0, 0, 0 }, 4, 5000, 10)).to.equal(4)
		end)

		it("choisit les plus proches, du plus proche au plus loin", function()
			local list = { candidate(80), candidate(20), candidate(50) }
			local picked = NightLights.pick(list, { 0, 0, 0 }, 3, 500, 5)
			expect(picked[1]).to.equal(2)
			expect(picked[2]).to.equal(3)
			expect(picked[3]).to.equal(1)
		end)

		it("écarte ce qui dépasse la distance maximale", function()
			local list = { candidate(30), candidate(300) }
			expect(#NightLights.pick(list, { 0, 0, 0 }, 8, 100, 5)).to.equal(1)
		end)

		it("espace les lumières : deux lanternes collées n'en donnent qu'une", function()
			local list = { candidate(20, "glow"), candidate(23, "glow"), candidate(60, "glow") }
			local picked = NightLights.pick(list, { 0, 0, 0 }, 8, 500, Data.LIGHT_MIN_SPACING)
			expect(#picked).to.equal(2)
		end)

		it(
			"préfère une lanterne à une vitre un peu plus proche, et garde les lumières déjà posées",
			function()
				local lantern = candidate(30, "glow")
				local window = candidate(25, "glass")
				expect(NightLights.pick({ window, lantern }, { 0, 0, 0 }, 1, 500, 5)[1]).to.equal(2)
				local near = candidate(30, "glass")
				local keep = candidate(35, "glass", true)
				expect(NightLights.pick({ near, keep }, { 0, 0, 0 }, 1, 500, 2)[1]).to.equal(2)
			end
		)

		it("renvoie une liste vide sans candidat ou sans limite", function()
			expect(#NightLights.pick({}, { 0, 0, 0 }, 8, 100, 5)).to.equal(0)
			expect(#NightLights.pick({ candidate(5) }, { 0, 0, 0 }, 0, 100, 5)).to.equal(0)
		end)
	end)

	describe("exclusions par mot entier (pilote)", function()
		it("ne confond pas l'eau avec un château, un bateau ou une place", function()
			for _, name in { "chateau_tour", "bateau", "PlacePavee", "tonneaux_pile", "Feuillu" } do
				expect(NightLights.exclusion(name)).to.equal(nil)
			end
		end)

		it("reconnaît les plans d'eau et les feux, quelle que soit l'écriture", function()
			expect(NightLights.exclusion("puits_pierre")).to.equal("water")
			expect(NightLights.exclusion("fontaine_statue")).to.equal("water")
			expect(NightLights.exclusion("PosteForge")).to.equal("fire")
			expect(NightLights.exclusion("Brasero2")).to.equal("fire")
		end)
	end)
end
