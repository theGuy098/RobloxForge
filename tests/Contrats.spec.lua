--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Contrats = Loader.load("logic", "Contrats")
local Rangs = Loader.load("logic", "Rangs")
local ContratsData = Loader.load("data", "ContratsData")
local RangsData = Loader.load("data", "RangsData")
local GameEventMap = Loader.load("logic", "GameEventMap")
local CraftRecipeData = Loader.load("data", "CraftRecipeData")
local Textes = Loader.load("data", "textes/Guilde")
local Repaires = Loader.load("data", "ReperesMonstresData")

local JOUR = 20816

local function carnet(rang)
	local c = Rangs.lire({ storyFlags = {} })
	c.rang = rang or 1
	Contrats.auJour(c, JOUR)
	return c
end

local function duType(vie, palier, jour)
	for _, contrat in Contrats.tableau(jour or JOUR, palier or 1) do
		if contrat.vie == vie then
			return contrat
		end
	end
end

-- Fait de jeu brut -> faits de quête, comme GameEvents les transmet.
local function jouer(c, evenement, charge, heure)
	local plan = assert(GameEventMap.plan(evenement, charge))
	local change = false
	for _, signal in plan.quests do
		change = Contrats.fait(c, signal.name, signal.payload, heure or 12) or change
	end
	return change
end

return function()
	describe("tableau", function()
		it("offre deux contrats par vie, à chaque palier, sur soixante jours", function()
			for jour = JOUR, JOUR + 60 do
				for palier = 1, ContratsData.paliers do
					local liste = Contrats.tableau(jour, palier)
					expect(#liste).to.equal(#ContratsData.vies * ContratsData.fentes)
					for _, contrat in liste do
						expect(contrat.minutes >= 5 and contrat.minutes <= 15).to.equal(true)
						expect(contrat.quantite >= 1).to.equal(true)
						expect(Contrats.trouver(contrat.id).cible).to.equal(contrat.cible)
					end
				end
			end
		end)

		it("ne cite ni lieu réservé ni secret", function()
			for _, repere in Contrats.reperes() do
				expect(ContratsData.lieuxReserves[repere.id]).to.equal(nil)
			end
		end)

		it("accepte des recettes qui existent", function()
			local connues = {}
			for _, recette in CraftRecipeData.recipes do
				connues[recette.id] = true
			end
			for _, lot in ContratsData.artisanat.val_d_aube do
				for _, id in lot.recettes do
					expect(connues[id]).to.equal(true)
				end
			end
		end)

		it("a ses textes dans les deux langues", function()
			for _, pack in { Textes.fr, Textes.en } do
				for _, vie in ContratsData.vies do
					for _, texte in ContratsData.textes[vie] do
						expect(pack[`contrat_{vie}_{texte.id}`]).to.be.ok()
					end
					for _, role in ContratsData.roles do
						expect(pack[`contrat_pour_{vie}_{role}`]).to.be.ok()
						expect(pack[`role_{role}`]).to.be.ok()
					end
				end
				for _, source in { ContratsData.recolte, ContratsData.artisanat } do
					for _, lot in source.val_d_aube do
						expect(pack[`lot_{lot.id}`]).to.be.ok()
					end
				end
				for _, id in Repaires.regions.val_d_aube.especes do
					expect(pack[`bete_{id}`]).to.be.ok()
				end
				for _, repere in Contrats.reperes() do
					expect(pack[`lieu_{repere.id}`]).to.be.ok()
				end
				for _, rang in RangsData.rangs do
					expect(pack[`rang_{rang.id}`]).to.be.ok()
					for _, cle in rang.ouvre do
						expect(pack[`rang_ouvre_{cle}`]).to.be.ok()
					end
				end
			end
			for cle in Textes.fr do
				expect(Textes.en[cle]).to.be.ok()
			end
		end)
	end)

	describe("avancée par les faits de jeu", function()
		it("compte la bonne bête, à la bonne heure seulement", function()
			local c = carnet()
			local contrat
			for jour = JOUR, JOUR + 60 do
				for _, un in Contrats.tableau(jour, 1) do
					if un.vie == "chasse" and un.heures ~= nil then
						contrat = un
						break
					end
				end
				if contrat then
					break
				end
			end
			c.jour = contrat.jour
			expect((Contrats.prendre(c, contrat.id, 3, 0))).to.equal(true)
			local dedans = contrat.heures[1]
			local dehors = contrat.heures[2] % 24
			local mort = { target = contrat.cible, species = contrat.cible }
			expect(jouer(c, "monsterKilled", { target = "autre", species = "autre" }, dedans)).to.equal(
				false
			)
			expect(jouer(c, "monsterKilled", mort, dehors)).to.equal(false)
			expect(jouer(c, "monsterKilled", mort, dedans)).to.equal(true)
			expect(c.enCours[1].fait).to.equal(1)
		end)

		it("compte récolte, fabrication et visite", function()
			local c = carnet()
			local recolte = duType("recolte")
			local artisanat = duType("artisanat")
			local tour = duType("exploration")
			for _, contrat in { recolte, artisanat, tour } do
				expect((Contrats.prendre(c, contrat.id, 3, 0))).to.equal(true)
			end
			local materiau = next(recolte.accepte)
			jouer(c, "resourceGathered", { target = materiau, amount = 1000 })
			jouer(c, "itemCrafted", { target = next(artisanat.accepte), amount = 1000 })
			for _, lieu in tour.lieux do
				local heure = if tour.heures then tour.heures[1] else 12
				jouer(c, "placeReached", { target = lieu }, heure)
				expect(jouer(c, "placeReached", { target = lieu }, heure)).to.equal(false)
			end
			for index, contrat in { recolte, artisanat, tour } do
				expect(Contrats.pret(contrat, c.enCours[index].fait)).to.equal(true)
			end
		end)

		it("remet à zéro un contrat « debout » quand on tombe", function()
			local c = carnet()
			local contrat
			for jour = JOUR, JOUR + 60 do
				for _, un in Contrats.tableau(jour, 1) do
					if un.debout then
						contrat = contrat or un
					end
				end
			end
			c.jour = contrat.jour
			Contrats.prendre(c, contrat.id, 3, 0)
			c.enCours[1].fait = 2
			expect(Contrats.tombe(c)).to.equal(true)
			expect(c.enCours[1].fait).to.equal(0)
		end)
	end)

	describe("abus et limites", function()
		it("refuse l'inconnu, l'ancien, le trop haut, le rang trop bas", function()
			local c = carnet()
			for _, id in
				{ "", "x", `{JOUR}.919`, `{JOUR}.119`, 12, duType("chasse", 1, JOUR - 1).id }
			do
				local ok, raison = Contrats.prendre(c, id, 20, 0)
				expect(ok).to.equal(false)
				expect(raison).to.equal("inconnu")
			end
			local haut = duType("chasse", 3)
			expect(select(2, Contrats.prendre(c, haut.id, 2, 0))).to.equal("niveau")
			expect(select(2, Contrats.prendre(c, haut.id, 20, 0))).to.equal("rang")
			c.rang = 0
			expect(select(2, Contrats.prendre(c, haut.id, 20, 0))).to.equal("pas_inscrit")
		end)

		it("tient trois contrats au plus et dix remises par jour", function()
			local c = carnet()
			local liste = Contrats.tableau(JOUR, 1)
			for index = 1, 3 do
				expect((Contrats.prendre(c, liste[index].id, 3, 0))).to.equal(true)
			end
			expect(select(2, Contrats.prendre(c, liste[1].id, 3, 0))).to.equal("deja_pris")
			expect(select(2, Contrats.prendre(c, liste[4].id, 3, 0))).to.equal("trop")
			c.enCours = {}
			c.rendus = { "90", "91", "92", "93", "94", "95", "96", "97", "98", "99" }
			expect(select(2, Contrats.prendre(c, liste[4].id, 3, 0))).to.equal("quota")
		end)

		it("laisse finir le lendemain, pas le surlendemain", function()
			local c = carnet()
			Contrats.prendre(c, duType("chasse").id, 3, 0)
			Contrats.auJour(c, JOUR + 1)
			expect(#c.enCours).to.equal(1)
			Contrats.auJour(c, JOUR + 2)
			expect(#c.enCours).to.equal(0)
		end)

		it("ne paie pas plus vite que le rythme permis", function()
			local c = carnet()
			local tour = duType("exploration")
			Contrats.prendre(c, tour.id, 3, 1000)
			c.enCours[1].fait = 2 ^ tour.quantite - 1
			local _, _, paie = Contrats.rendre(c, tour.id, 1000)
			expect(paie.xp).to.equal(0)
			expect(paie.ecus).to.equal(0)
		end)
	end)
end
