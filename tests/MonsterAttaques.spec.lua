--!nocheck
local Attaques, Reglages, Catalogue
if game ~= nil then
	local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
	Attaques = require(shared.logic.monstres.Attaques)
	Reglages = require(shared.data.monstres.equilibrage)
	Catalogue = require(shared.data.monstres.catalogue)
else
	Attaques = require("../src/shared/logic/monstres/Attaques")
	Reglages = require("../src/shared/data/monstres/equilibrage")
	Catalogue = require("../src/shared/data/monstres/catalogue")
end

return function()
	local attaques = Attaques.new(Reglages)
	local CALME = { etourdi = false, gele = false, ralenti = false }

	local DEF = {
		m1 = { portee = "Melee", coups = 2, cadenceKey = "normale" },
		charge = { longueur = 12, preparation = 0.9 },
		cone = { angle = 90, portee = 8, preparation = 0.9 },
	}

	local function profil()
		return attaques.profil(DEF, 4, 4)
	end

	-- État dont les attaques spéciales ne sont pas encore prêtes : seul le M1 peut partir.
	local function seulM1()
		local etat = attaques.nouvelEtat()
		etat.pretSpeciale = 1000
		return etat
	end

	local function effet(type, expiresAt)
		return { type = type, expiresAt = expiresAt, magnitude = 1, interval = 0 }
	end

	local function compter(etat, depuis, jusqua)
		local total = 0
		for pas = 0, math.ceil((jusqua - depuis) / 0.05) do
			local dus = attaques.avancer(etat, depuis + pas * 0.05)
			total += #dus
		end
		return total
	end

	describe("réglages", function()
		it("chaque entrée du catalogue donne un profil valide", function()
			for id, def in Catalogue do
				local reglage = attaques.profil(def, def.taille, def.taille)
				local classe = Reglages.m1.classes[def.m1.portee]
				expect(classe).to.be.ok()
				local portee = reglage.m1.rayon - reglage.largeur / 2
				expect(portee >= classe.portee[1] and portee <= classe.portee[2]).to.equal(true)
				expect(
					reglage.m1.preparation == Reglages.m1.preparation.petit
						or reglage.m1.preparation == Reglages.m1.preparation.moyen
						or reglage.m1.preparation == Reglages.m1.preparation.gros
				).to.equal(true)
				expect(reglage.charge.longueur >= 8 and reglage.charge.longueur <= 20).to.equal(
					true
				)
				expect(reglage.cone.angle >= 60 and reglage.cone.angle <= 120).to.equal(true)
				expect(reglage.charge.recuperation >= 0.5 and reglage.charge.recuperation <= 0.8).to.equal(
					true
				)
				expect(type(id)).to.equal("string")
			end
		end)

		it("une espèce absente du catalogue a des valeurs de repli", function()
			local reglage = attaques.profil(nil, 4, 4)
			expect(reglage.m1.coups).to.equal(Reglages.repli.m1.coups)
			expect(reglage.charge.longueur).to.equal(Reglages.repli.charge.longueur)
			expect(reglage.cone.angle).to.equal(Reglages.repli.cone.angle)
			local partiel =
				attaques.profil({ m1 = { portee = "?", coups = 9, cadenceKey = "?" } }, 4, 4)
			expect(partiel.m1.coups).to.equal(3)
			expect(partiel.m1.cadence).to.equal(Reglages.cadences.normale)
		end)
	end)

	describe("M1", function()
		it("frappe à l'heure, puis attend sa cadence", function()
			local etat, reglage = seulM1(), profil()
			expect(attaques.choisir(etat, reglage, CALME, 5, 10)).to.equal("m1")
			local attaque = attaques.lancer(etat, reglage, "m1", 10, 1)
			expect(#attaques.avancer(etat, 10 + attaque.preparation - 0.01)).to.equal(0)
			expect(compter(etat, 10 + attaque.preparation, 11)).to.equal(2)
			expect(etat.attaque).to.equal(nil)
			expect(attaques.choisir(etat, reglage, CALME, 5, 11)).to.equal(nil)
			expect(attaques.choisir(etat, reglage, CALME, 5, 10 + reglage.m1.cadence)).to.equal(
				"m1"
			)
		end)

		it("ne part pas hors de portée", function()
			local etat, reglage = seulM1(), profil()
			expect(attaques.choisir(etat, reglage, CALME, reglage.m1.rayon + 0.1, 10)).to.equal(nil)
		end)

		it("est annulé par un coup pendant sa préparation", function()
			local etat, reglage = seulM1(), profil()
			attaques.lancer(etat, reglage, "m1", 10, 1)
			expect(attaques.interrompre(etat, "coup", 10.05)).to.equal(true)
			expect(etat.attaque).to.equal(nil)
			expect(compter(etat, 10.05, 12)).to.equal(0)
		end)

		it("un coup annule aussi la suite d'un enchaînement", function()
			local etat, reglage = seulM1(), profil()
			local attaque = attaques.lancer(etat, reglage, "m1", 10, 1)
			expect(#attaques.avancer(etat, attaque.impacts[1])).to.equal(1)
			expect(attaques.interrompre(etat, "coup", attaque.impacts[1] + 0.01)).to.equal(true)
			expect(compter(etat, attaque.impacts[1], 12)).to.equal(0)
		end)

		it(
			"l'étourdissement léger bloque le M1 et s'allonge à chaque coup, avec un plafond",
			function()
				local etat, reglage = seulM1(), profil()
				attaques.interrompre(etat, "coup", 10)
				expect(attaques.choisir(etat, reglage, CALME, 5, 10.3)).to.equal(nil)
				attaques.interrompre(etat, "coup", 10.3)
				expect(etat.finSonne).to.be.near(10.8)
				expect(attaques.choisir(etat, reglage, CALME, 5, 10.7)).to.equal(nil)
				expect(attaques.choisir(etat, reglage, CALME, 5, 10.8)).to.equal("m1")
				for _ = 1, 10 do
					attaques.interrompre(etat, "coup", 20)
				end
				expect(etat.finSonne).to.be.near(20 + Reglages.controles.etourdissementLegerMax)
			end
		)
	end)

	describe("contrôles", function()
		it("un monstre étourdi ou gelé ne lance aucune attaque", function()
			for _, type in { "stun", "freeze" } do
				local etat, reglage = attaques.nouvelEtat(), profil()
				local subi = attaques.controle({ effet(type, 20) }, 10)
				expect(attaques.facteur(subi)).to.equal(0)
				for _, distance in { 2, 5, 9, 12 } do
					expect(attaques.choisir(etat, reglage, subi, distance, 10)).to.equal(nil)
				end
			end
		end)

		it("un contrôle annule l'attaque en cours, quelle qu'elle soit", function()
			for _, genre in { "m1", "charge", "cone" } do
				local etat = attaques.nouvelEtat()
				attaques.lancer(etat, profil(), genre, 10, 1, 12)
				expect(attaques.interrompre(etat, "controle", 10.1)).to.equal(true)
				expect(compter(etat, 10.1, 14)).to.equal(0)
			end
		end)

		it("un coup n'annule ni la charge ni le cône", function()
			for _, genre in { "charge", "cone" } do
				local etat = attaques.nouvelEtat()
				attaques.lancer(etat, profil(), genre, 10, 1, 12)
				expect(attaques.interrompre(etat, "coup", 10.1)).to.equal(false)
				expect(etat.attaque.genre).to.equal(genre)
			end
		end)

		it("la brûlure annule une préparation, une fois par seconde au plus", function()
			local etat, reglage = attaques.nouvelEtat(), profil()
			attaques.lancer(etat, reglage, "cone", 10, 1)
			expect(attaques.interrompre(etat, "brulure", 10.1)).to.equal(true)
			attaques.lancer(etat, reglage, "charge", 10.2, 1, 12)
			expect(attaques.interrompre(etat, "brulure", 10.6)).to.equal(false)
			attaques.avancer(etat, 11.15)
			expect(attaques.interrompre(etat, "brulure", 11.15)).to.equal(false) -- déjà partie
			attaques.lancer(etat, reglage, "cone", 11.2, 1)
			expect(attaques.interrompre(etat, "brulure", 11.3)).to.equal(true)
		end)

		it("le ralentissement allonge préparation et cadence", function()
			local subi = attaques.controle({ effet("slow", 20) }, 10)
			local facteur = attaques.facteur(subi)
			expect(facteur).to.equal(0.6)
			local reglage = profil()
			local attaque = attaques.lancer(attaques.nouvelEtat(), reglage, "m1", 10, facteur)
			expect(attaque.preparation).to.be.near(reglage.m1.preparation / 0.6)
		end)

		it("ignore les effets terminés et les retire, sauf ceux à pulsations", function()
			local effets = {
				effet("stun", 5),
				{ type = "burn", expiresAt = 5, magnitude = 0, interval = 1, nextTickAt = 4 },
			}
			expect(attaques.controle(effets, 10).etourdi).to.equal(false)
			Attaques.purger(effets, 10)
			expect(#effets).to.equal(1)
			expect(effets[1].type).to.equal("burn")
		end)

		it("repère la pulsation de brûlure à venir", function()
			local effets = {
				{ type = "burn", expiresAt = 20, magnitude = 0, interval = 1, nextTickAt = 11 },
			}
			expect(Attaques.brulurePrete(effets, 10.9)).to.equal(false)
			expect(Attaques.brulurePrete(effets, 11)).to.equal(true)
		end)
	end)

	describe("charge et cône", function()
		it("la préparation dure le temps du marqueur, puis vient la récupération", function()
			local etat, reglage = attaques.nouvelEtat(), profil()
			local attaque = attaques.lancer(etat, reglage, "charge", 10, 1, 12)
			expect(attaque.preparation).to.be.near(0.9)
			expect(attaque.finFrappe).to.be.near(10.9 + 12 / Reglages.charge.vitesse)
			expect(attaque.debut + attaque.duree - attaque.finFrappe).to.be.near(
				reglage.charge.recuperation
			)
			expect(attaques.enRecuperation(etat, 10.95)).to.equal(false)
			expect(attaques.enRecuperation(etat, attaque.finFrappe)).to.equal(true)
		end)

		it("part au bon moment et s'espace des autres attaques spéciales", function()
			local etat, reglage = attaques.nouvelEtat(), profil()
			attaques.engager(etat, 10)
			expect(attaques.choisir(etat, reglage, CALME, 8, 10)).to.equal("m1")
			expect(attaques.choisir(etat, reglage, CALME, 8, 11.5)).to.equal("charge")
			local attaque = attaques.lancer(etat, reglage, "charge", 11.5, 1, 12)
			local fin = attaque.debut + attaque.duree
			attaques.avancer(etat, fin)
			attaques.avancer(etat, fin)
			expect(etat.attaque).to.equal(nil)
			expect(attaques.choisir(etat, reglage, CALME, 8, fin + 0.1)).to.equal("m1")
			expect(attaques.choisir(etat, reglage, CALME, 8, fin + Reglages.entreSpeciales)).to.equal(
				"cone"
			)
		end)
	end)

	describe("géométrie", function()
		-- Monstre en (10, 10) tourné vers +x : largeur 4, charge de 12, cône de 90° et rayon 10.
		local function dansRectangle(x, z)
			local zone = Attaques.zoneCharge(profil(), 12)
			return Attaques.dansZone(zone, 10, 10, 1, 0, x, z)
		end

		local function dansCone(x, z)
			return Attaques.dansZone(Attaques.zoneCone(profil()), 10, 10, 1, 0, x, z)
		end

		it("rectangle : largeur du monstre, longueur jusqu'à son avant à l'arrivée", function()
			expect(dansRectangle(10, 10)).to.equal(true)
			expect(dansRectangle(23.9, 11.9)).to.equal(true)
			expect(dansRectangle(23.9, 8.1)).to.equal(true)
			expect(dansRectangle(24.1, 10)).to.equal(false)
			expect(dansRectangle(9.9, 10)).to.equal(false)
			expect(dansRectangle(15, 12.1)).to.equal(false)
			expect(dansRectangle(15, 7.9)).to.equal(false)
		end)

		it("cône : exactement l'angle et le rayon du marqueur", function()
			local function point(degres, distance)
				return 10 + math.cos(math.rad(degres)) * distance,
					10 + math.sin(math.rad(degres)) * distance
			end
			for _, degres in { -44, 0, 44 } do
				expect(dansCone(point(degres, 9.9))).to.equal(true)
				expect(dansCone(point(degres, 10.1))).to.equal(false)
			end
			for _, degres in { -46, 46, 180 } do
				expect(dansCone(point(degres, 5))).to.equal(false)
			end
		end)

		it("balayage : seul le tronçon parcouru touche", function()
			local reglage = profil()
			local function touche(x, depuis, jusqua)
				return Attaques.dansBalayage(reglage, 12, 10, 10, 1, 0, depuis, jusqua, x, 10)
			end
			expect(touche(11, 0, 4)).to.equal(true)
			expect(touche(20, 0, 4)).to.equal(false)
			expect(touche(20, 4, 10)).to.equal(true)
			expect(touche(11, 8, 12)).to.equal(false)
		end)

		it("M1 : arc devant, et corps à corps de tout côté", function()
			local reglage = profil()
			local function touche(x, z)
				return Attaques.toucheM1(reglage, 0, 0, 0, -1, x, z)
			end
			expect(touche(0, -(reglage.m1.rayon - 0.1))).to.equal(true)
			expect(touche(0, -(reglage.m1.rayon + 0.1))).to.equal(false)
			expect(touche(0, 5)).to.equal(false)
			expect(touche(0, 1.5)).to.equal(true)
		end)
	end)
end
