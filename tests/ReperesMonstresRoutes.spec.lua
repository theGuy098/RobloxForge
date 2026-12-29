--!nocheck
-- Repaires des routes et de Hautépine : espèces disponibles seulement, hors des villes, des routes, de l'eau et des
-- lieux de l'histoire, niveaux accordés, pas plus de bêtes autour d'un joueur qu'au Val d'Aube, et l'histoire ne
-- passe à la vraie chasse que lorsque tout est prêt.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CarteRelief = Loader.load("logic", "CarteRelief")
local Carte = Loader.load("data", "carte")
local ReperesMonstres = Loader.load("logic", "ReperesMonstres")
local Region = Loader.load("logic", "Region")
local RegionMap = Loader.load("data", "RegionMap")
local StoryFlow = Loader.load("logic", "StoryFlow")
local Data = Loader.load("data", "ReperesMonstresData")
local Routes = Loader.load("data", "ReperesMonstresRoutes")
local Retires = Loader.load("data", "monstres/retires")
local Spawning = Loader.load("logic", "Spawning")
local Bestiary = Loader.load("data", "Bestiary")
local ContinentData = Loader.load("data", "ContinentData")

local GRAINES = { 4107, 1, 2, 3, 77 }
local CARTE_DE = {
	brechemoulin = "val_d_aube",
	route_capitale = "val_d_aube",
	hautepine = "marches_sylvestres",
}

local reader = CarteRelief.new(Carte)

local memo = {}
local function placer(zone, graine)
	local cle = zone.id .. graine
	memo[cle] = memo[cle] or { ReperesMonstres.placer(zone, reader, nil, graine) }
	return memo[cle][1], memo[cle][2]
end

-- Le plus grand nombre de bêtes qu'un joueur peut avoir posées autour de lui.
local function densite(repaires)
	local plus = 0
	for _, a in repaires do
		local n = 0
		for _, b in repaires do
			if (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 <= Routes.retrait ^ 2 then
				n += #b.membres
			end
		end
		plus = math.max(plus, n)
	end
	return plus
end

return function()
	describe("Repaires des routes", function()
		it("n'annonce que des espèces connues, disponibles et avec un comportement", function()
			local spawning = Spawning.new(Bestiary, ContinentData)
			for _, zone in Routes.zones do
				expect(#zone.especes >= 3).to.equal(true)
				for _, id in zone.especes do
					local fiche = zone.fiches[id]
					expect(spawning.species(id) ~= nil).to.equal(true)
					expect(Retires.retiree(id)).to.equal(false)
					expect(Routes.disponible(id)).to.equal(true)
					expect(fiche.comportement.annonce.secondes >= Data.annonceMin).to.equal(true)
				end
				expect(Routes.zonePrete(zone)).to.equal(true)
			end
			-- Une espèce sans modèle envoyé ne compte pas.
			expect(Routes.disponible("faucon_des_digues")).to.equal(false)
			expect(Routes.disponible("chouette_grise")).to.equal(false)
		end)

		it("ne pose rien dans une ville, sur une route, dans l'eau ou un lieu nommé", function()
			for _, zone in Routes.zones do
				for _, graine in GRAINES do
					local repaires, rapport = placer(zone, graine)
					expect(rapport.poses >= rapport.voulus * 0.8).to.equal(true)
					for _, id in zone.especes do
						expect(rapport.parEspece[id] >= 3).to.equal(true)
					end
					for _, r in repaires do
						local fiche = zone.fiches[r.espece]
						local _, eau, _, _, _, axe, demi = reader.sample(r.x, r.z)
						expect(eau).to.equal(nil)
						expect(axe - demi >= fiche.route[1]).to.equal(true)
						expect(Region.regionAt(r.x, r.z)).to.equal(CARTE_DE[zone.id])
						expect(r.niveau >= fiche.niveaux[1] and r.niveau <= fiche.niveaux[2]).to.equal(
							true
						)
						for _, membre in r.membres do
							expect(ReperesMonstres.horsLieux(zone, membre.x, membre.z)).to.equal(
								true
							)
							for _, ville in RegionMap.towns do
								-- Auréval : son disque couvre la campagne, l'emprise bâtie fait foi.
								if ville.id ~= "aureval" then
									local d = (membre.x - ville.x) ^ 2 + (membre.z - ville.z) ^ 2
									expect(d > ville.radius ^ 2).to.equal(true)
								end
							end
							for _, lieu in RegionMap.places do
								local d = (membre.x - lieu.x) ^ 2 + (membre.z - lieu.z) ^ 2
								expect(d > 100 ^ 2).to.equal(true)
							end
						end
					end
				end
			end
		end)

		it("garde moins de bêtes autour d'un joueur que le Val d'Aube", function()
			for _, graine in GRAINES do
				local val =
					densite((ReperesMonstres.placer(Data.regions.val_d_aube, reader, nil, graine)))
				for _, zone in Routes.zones do
					expect(densite((placer(zone, graine))) <= val).to.equal(true)
				end
			end
		end)

		it("remplace les gestes d'histoire par la chasse seulement quand tout est prêt", function()
			local profil = { services = {} }
			local tout = {
				monstresVal = true,
				recolte = true,
				repairesRoute = true,
				repairesSylve = true,
			}
			local ready = StoryFlow.readiness(tout, profil)
			expect(ready.chasse_loin).to.equal(true)
			expect(ready.bois_loin).to.equal(true)
			for _, coupe in { "monstresVal", "repairesRoute", "repairesSylve" } do
				local partiel = table.clone(tout)
				partiel[coupe] = false
				expect(StoryFlow.readiness(partiel, profil).chasse_loin).to.equal(false)
			end
			expect(StoryFlow.readiness({ recolte = true }, profil).bois_loin).to.equal(false)
			expect(StoryFlow.readiness({ repairesSylve = true }, profil).bois_loin).to.equal(false)

			local avant = Routes.especesMin
			Routes.especesMin = 9
			local pasPret = StoryFlow.readiness(tout, profil).chasse_loin
			Routes.especesMin = avant
			expect(pasPret).to.equal(false)
		end)
	end)
end
