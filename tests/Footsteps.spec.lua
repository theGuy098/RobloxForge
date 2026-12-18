--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Footsteps = Loader.load("logic", "Footsteps")

local function inFamilies(family: string): boolean
	return table.find(Footsteps.FAMILIES, family) ~= nil
end

return function()
	describe("famille sonore des matériaux", function()
		it("range l'herbe et le feuillage dans l'herbe", function()
			expect(Footsteps.family("Grass")).to.equal("herbe")
			expect(Footsteps.family("LeafyGrass")).to.equal("herbe")
		end)

		it("range le sable et le grès dans le sable", function()
			expect(Footsteps.family("Sand")).to.equal("sable")
			expect(Footsteps.family("Sandstone")).to.equal("sable")
		end)

		it("range le bois et les planches dans le bois", function()
			expect(Footsteps.family("Wood")).to.equal("bois")
			expect(Footsteps.family("WoodPlanks")).to.equal("bois")
		end)

		it("range le métal, la neige, l'eau et le tissu dans leur famille", function()
			expect(Footsteps.family("CorrodedMetal")).to.equal("metal")
			expect(Footsteps.family("Snow")).to.equal("neige")
			expect(Footsteps.family("Ice")).to.equal("neige")
			expect(Footsteps.family("Water")).to.equal("eau")
			expect(Footsteps.family("Fabric")).to.equal("tapis")
		end)

		it("range le béton, la pierre et le pavé dans la pierre", function()
			expect(Footsteps.family("Concrete")).to.equal("pierre")
			expect(Footsteps.family("Pavement")).to.equal("pierre")
			expect(Footsteps.family("Cobblestone")).to.equal("pierre")
		end)

		it("range la boue et la terre dans la terre", function()
			expect(Footsteps.family("Mud")).to.equal("terre")
			expect(Footsteps.family("Ground")).to.equal("terre")
		end)

		it("prend la terre pour un matériau inconnu", function()
			expect(Footsteps.family("MatiereInconnue")).to.equal("terre")
		end)

		it("prend la terre pour une valeur absente ou d'un autre type", function()
			expect(Footsteps.family(nil)).to.equal("terre")
			expect(Footsteps.family(12)).to.equal("terre")
		end)

		it("ne produit jamais une famille hors de la liste", function()
			for _, material in
				{ "Grass", "Sand", "Wood", "Metal", "Snow", "Water", "Fabric", "Ice", "Air" }
			do
				expect(inFamilies(Footsteps.family(material))).to.be.ok()
			end
		end)
	end)

	describe("cadence des pas", function()
		it("ne fait aucun pas à l'arrêt", function()
			expect(Footsteps.interval(0, false)).to.equal(nil)
			expect(Footsteps.interval(0.5, true)).to.equal(nil)
		end)

		it("refuse une vitesse invalide", function()
			expect(Footsteps.interval(0 / 0, false)).to.equal(nil)
			expect(Footsteps.interval(math.huge, false)).to.equal(nil)
		end)

		it("borne la cadence à 0,22 s pour une vitesse élevée", function()
			expect(Footsteps.interval(16, false)).to.equal(0.22)
		end)

		it("calcule la cadence de marche à vitesse modérée", function()
			expect(Footsteps.interval(4, false)).to.be.near(0.6)
		end)

		it("calcule la cadence de course à vitesse modérée", function()
			expect(Footsteps.interval(4, true)).to.be.near(0.8)
		end)

		it("borne la cadence à 0,9 s pour une vitesse très faible", function()
			expect(Footsteps.interval(1.2, false)).to.equal(0.9)
		end)
	end)

	describe("identifiants des sons", function()
		it("tourne sur les quatre variantes d'une famille", function()
			expect(Footsteps.soundId("herbe", 0)).to.equal("step_herbe_1")
			expect(Footsteps.soundId("herbe", 1)).to.equal("step_herbe_2")
			expect(Footsteps.soundId("herbe", 2)).to.equal("step_herbe_3")
			expect(Footsteps.soundId("herbe", 3)).to.equal("step_herbe_4")
			expect(Footsteps.soundId("herbe", 4)).to.equal("step_herbe_1")
		end)

		it("reste valide pour un numéro de pas négatif", function()
			expect(Footsteps.soundId("pierre", -1)).to.equal("step_pierre_4")
		end)

		it("remplace une famille inconnue par la terre", function()
			expect(Footsteps.soundId("lave", 0)).to.equal("step_terre_1")
		end)

		it("ne produit que des identifiants de la forme step_famille_n", function()
			for _, family in Footsteps.FAMILIES do
				for step = 0, 7 do
					local id = Footsteps.soundId(family, step)
					expect(string.match(id, "^step_%a+_[1-4]$")).to.be.ok()
				end
			end
		end)
	end)

	describe("variations par pas", function()
		it("donne la même variation pour la même graine et le même pas", function()
			local first = Footsteps.variation("joueur-7", 12)
			local second = Footsteps.variation("joueur-7", 12)
			expect(first.volume).to.equal(second.volume)
			expect(first.pitch).to.equal(second.pitch)
		end)

		it("reste dans ±12 % de volume et ±6 % de hauteur", function()
			local inRange = true
			for step = 0, 199 do
				local roll = Footsteps.variation("joueur-test", step)
				if math.abs(roll.volume - 1) > 0.12 or math.abs(roll.pitch - 1) > 0.06 then
					inRange = false
				end
			end
			expect(inRange).to.be.ok()
		end)

		it("varie d'un pas à l'autre", function()
			local seen = {}
			local count = 0
			for step = 0, 19 do
				local roll = Footsteps.variation("joueur-test", step)
				local key = string.format("%.4f", roll.volume)
				if not seen[key] then
					seen[key] = true
					count += 1
				end
			end
			expect(count > 1).to.be.ok()
		end)
	end)

	describe("audition et volume", function()
		it("entend un pas à moins de 45 studs", function()
			expect(Footsteps.audible(0)).to.be.ok()
			expect(Footsteps.audible(44.9)).to.be.ok()
		end)

		it("n'entend pas un pas à 45 studs ou au-delà", function()
			expect(Footsteps.audible(45)).to.never.equal(true)
			expect(Footsteps.audible(120)).to.never.equal(true)
		end)

		it("ne tient pas compte d'une distance négative ou invalide", function()
			expect(Footsteps.audible(-1)).to.never.equal(true)
			expect(Footsteps.audible(0 / 0)).to.never.equal(true)
		end)

		it("garde le plein volume jusqu'à 10 studs", function()
			expect(Footsteps.volume(0)).to.equal(1)
			expect(Footsteps.volume(10)).to.equal(1)
		end)

		it("décroît linéairement entre 10 et 45 studs", function()
			expect(Footsteps.volume(27.5)).to.be.near(0.5)
		end)

		it("est nul à 45 studs et au-delà", function()
			expect(Footsteps.volume(45)).to.equal(0)
			expect(Footsteps.volume(80)).to.equal(0)
		end)

		it("est nul pour une distance négative ou invalide", function()
			expect(Footsteps.volume(-3)).to.equal(0)
			expect(Footsteps.volume(0 / 0)).to.equal(0)
		end)
	end)

	describe("plafond de sons simultanés", function()
		it("autorise 8 pas sur ordinateur et 4 sur mobile", function()
			expect(Footsteps.maxConcurrent(false)).to.equal(8)
			expect(Footsteps.maxConcurrent(true)).to.equal(4)
		end)

		it("refuse un pas de plus quand le plafond est atteint", function()
			expect(Footsteps.canStart(3, true)).to.be.ok()
			expect(Footsteps.canStart(4, true)).to.never.equal(true)
			expect(Footsteps.canStart(7, false)).to.be.ok()
			expect(Footsteps.canStart(8, false)).to.never.equal(true)
		end)

		it("refuse tout pas si le nombre actif est invalide", function()
			expect(Footsteps.canStart(0 / 0, false)).to.never.equal(true)
		end)
	end)
end
