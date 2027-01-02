--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local FetesData = Loader.load("data", "FetesData")
local SeasonEventData = Loader.load("data", "SeasonEventData")
local SeasonEvents = Loader.load("logic", "SeasonEvents")
local Fetes = Loader.load("logic", "Fetes")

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
end
