--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local FetesData = Loader.load("data", "FetesData")
local SeasonEventData = Loader.load("data", "SeasonEventData")
local SeasonEvents = Loader.load("logic", "SeasonEvents")
local Fetes = Loader.load("logic", "Fetes")
local FetesVieData = Loader.load("data", "FetesVieData")
local FetesVie = Loader.load("logic", "FetesVie")

return function()
	local solstice = SeasonEvents.timeOf(2026, 12, 22)

	describe("Fetes", function()
		it("a des activités et des textes fr/en pour chaque fête", function()
			if game ~= nil then
				return
			end
			local Textes = (require :: any)("../src/shared/data/textes/Fetes")
			for _, event in SeasonEventData.events do
				assert(#Fetes.activites(event.id, true) == 3, event.id)
				for _, pack in { Textes.fr, Textes.en } do
					assert(pack[event.id] and pack[event.id .. "_texte"], event.id)
				end
			end
			for key in Textes.fr do
				assert(Textes.en[key], key)
			end
		end)

		it("paie chaque activité puis le tout une seule fois", function()
			local profile: any = {}
			local total = 0
			local goals = FetesData.activites.solstice_de_glace
			for kind, goal in goals do
				for _ = 1, goal + 5 do
					for _, gain in Fetes.compter(profile, solstice, kind, true) do
						total += gain.ecus
					end
				end
			end
			expect(total).to.equal(3 * FetesData.ecusActivite + FetesData.ecusTout)
		end)

		it("garde la même occurrence au nouvel an et repart l'année d'après", function()
			local profile: any = {}
			Fetes.compter(profile, solstice, "chasse", true)
			Fetes.compter(profile, SeasonEvents.timeOf(2027, 1, 2), "chasse", true)
			expect(profile.fetes.solstice_de_glace.faits.chasse).to.equal(2)
			Fetes.compter(profile, SeasonEvents.timeOf(2027, 12, 22), "chasse", true)
			expect(profile.fetes.solstice_de_glace.faits.chasse).to.equal(1)
		end)

		it("ne demande pas de cuisiner quand la cuisine est éteinte", function()
			expect(#Fetes.activites("solstice_de_glace", false)).to.equal(2)
			expect(#Fetes.compter({}, solstice, "cuisine", false)).to.equal(0)
		end)

		it("ne paie ni ne réécrit un champ abîmé, et rien hors fête", function()
			for _, bad in { 3, "x", { solstice_de_glace = 4 } } do
				local profile: any = { fetes = bad }
				expect(#Fetes.compter(profile, solstice, "chasse", true)).to.equal(0)
				expect(profile.fetes).to.equal(bad)
				Fetes.calendrier(profile, solstice, true)
			end
			local calm: any = {}
			Fetes.compter(calm, SeasonEvents.timeOf(2027, 5, 1), "chasse", true)
			expect(calm.fetes).to.equal(nil)
		end)

		it("liste la fête en cours puis les cinq suivantes", function()
			local list = Fetes.calendrier({}, solstice, true)
			expect(#list).to.equal(6)
			expect(list[1].id).to.equal("solstice_de_glace")
			expect(list[1].encours).to.equal(true)
			expect(list[2].id).to.equal("invasion_gobeline")
			expect(list[2].mois).to.equal(3)
		end)
	end)

	describe("FetesVie", function()
		it(
			"a pour chaque fête un décor léger, un moment, une tenue offerte et des textes",
			function()
				local offertes = {}
				for _, tenue in FetesVieData.tenues do
					if tenue.prix == nil then
						offertes[tenue.fete] = (offertes[tenue.fete] or 0) + 1
					end
					assert(FetesVieData.formes[tenue.forme], tenue.id)
				end
				for _, event in SeasonEventData.events do
					local fiche = FetesVieData.fetes[event.id]
					assert(fiche and #fiche.decor <= 10, event.id)
					expect(offertes[event.id]).to.equal(1)
					assert(FetesVie.tenue(event.rewards.cosmetic), event.rewards.cosmetic)
					for _, piece in fiche.decor do
						assert(FetesVieData.tailles[piece[1]], piece[1])
					end
				end
			end
		)

		it("vend pendant la fête seulement, une fois, au prix remisé", function()
			local profile: any = {}
			local prix = FetesVie.prix(120, solstice)
			expect(prix).to.equal(114)
			expect(select(2, FetesVie.acheter(profile, "echarpe_givre", solstice, 10))).to.equal(
				"ecus"
			)
			expect(FetesVie.acheter(profile, "echarpe_givre", solstice, 500)).to.equal(prix)
			expect(select(2, FetesVie.acheter(profile, "echarpe_givre", solstice, 500))).to.equal(
				"deja"
			)
			for _, refused in { "echarpe_moisson", "manteau_de_givre", "rien" } do
				expect(select(2, FetesVie.acheter(profile, refused, solstice, 500))).to.equal(
					"pas_en_vente"
				)
			end
			expect(FetesVie.porter(profile, "chapeau_givre")).to.equal(false)
			expect(FetesVie.porter(profile, "echarpe_givre")).to.equal(true)
			expect(select(2, FetesVie.lire(profile))).to.equal("echarpe_givre")
			FetesVie.porter(profile, nil)
			expect(select(2, FetesVie.lire(profile))).to.equal(nil)
		end)

		it("donne la tenue offerte une fois, et les écus du moment une fois par jour", function()
			local profile: any = {}
			expect(FetesVie.offrir(profile, "solstice_de_glace")).to.equal("manteau_de_givre")
			expect(FetesVie.offrir(profile, "solstice_de_glace")).to.equal(nil)
			local debut = SeasonEvents.timeOf(2026, 12, 22) + 16 * 3600
			expect(FetesVie.moment("solstice_de_glace", debut)).to.equal(debut)
			expect(FetesVie.moment("solstice_de_glace", debut - 1)).to.equal(nil)
			expect(FetesVie.moment("solstice_de_glace", debut + 600)).to.equal(nil)
			expect(FetesVie.moment("grande_chasse", debut)).to.equal(nil)
			expect(FetesVie.reussir(profile, "solstice_de_glace", debut)).to.equal(40)
			expect(FetesVie.reussir(profile, "solstice_de_glace", debut + 60)).to.equal(nil)
			expect(FetesVie.reussir(profile, "solstice_de_glace", debut + 86400)).to.equal(40)
		end)

		it("ne touche pas à un champ abîmé", function()
			for _, bad in { "x", { garde = 3 } } do
				local profile: any = { fetes = bad }
				expect(FetesVie.garde(profile)).to.equal(nil)
				expect(FetesVie.porter(profile, nil)).to.equal(false)
				expect(FetesVie.reussir(profile, "solstice_de_glace", solstice)).to.equal(nil)
				expect(profile.fetes).to.equal(bad)
			end
		end)
	end)
end
