--!nocheck
-- Villes des services : mêmes villes et mêmes positions pour le marché, les coffres, les passeurs et les contrats ;
-- repères posés selon les drapeaux, dans leur ville, hors de l'eau et des murs connus des plans.
local Loader = (require :: any)("./support/Loader")

return function()
	if game ~= nil then
		return
	end
	local fs = (require :: any)("@lune/fs")
	local serde = (require :: any)("@lune/serde")
	local function json(path)
		return serde.decode("json", fs.readFile(path))
	end

	local Data = Loader.load("data", "ServicesVilleData")
	local ServicesVille = Loader.load("logic", "ServicesVille")
	local Coffres = Loader.load("logic", "Coffres")
	local CoffresData = Loader.load("data", "CoffresData")
	local PasseursData = Loader.load("data", "PasseursData")
	local PrisonData = Loader.load("data", "PrisonData")
	local CrimeData = Loader.load("data", "CrimeData")
	local RegionMap = Loader.load("data", "RegionMap")
	local MarketTownData = Loader.load("data", "MarketTownData")
	local MarketData = Loader.load("data", "MarketData")
	local MarketVilles = Loader.load("logic", "MarketVilles")
	local Market = Loader.load("logic", "Market")

	local TOUS = { coffres = true, passeurs = true, crime = true, prison = true, guilde = true }

	local function parId(liste)
		local map, n = {}, 0
		for _, ville in liste do
			map[ville.id] = ville
			n += 1
		end
		return map, n
	end

	describe("Villes : une seule carte", function()
		it("marché, coffres, passeurs et contrats voient les mêmes villes", function()
			local contrats, total = parId(RegionMap.towns)
			local coffres, nCoffres = parId(CoffresData.towns)
			local marche, nMarche = parId(MarketVilles.villes(false, false))
			expect(nCoffres).to.equal(total)
			expect(nMarche).to.equal(total)
			expect(#MarketTownData.cities).to.equal(total)
			expect(#MarketVilles.donnees(false).cities).to.equal(total)
			for id, ville in contrats do
				for _, autre in { coffres[id], marche[id] } do
					expect(autre.x).to.equal(ville.x)
					expect(autre.z).to.equal(ville.z)
					expect(autre.radius).to.equal(ville.radius)
				end
				expect(table.find(MarketTownData.cities, id)).to.be.ok()
				-- Les passeurs : le repère est dans la ville que logic/Passeurs y reconnaîtra.
				expect(Data.villes[id]).to.be.ok()
			end
			for id in PasseursData.arrivals do
				expect(contrats[id]).to.be.ok()
			end
			for id in Data.villes do
				expect(contrats[id]).to.be.ok()
			end
		end)

		it("ouvre un carnet dans chaque ville réelle, là où elle est", function()
			local data = MarketVilles.donnees(false)
			local market, carnets = Market.new(data), {}
			for _, id in MarketVilles.carnets(false) do
				carnets[id] = market.newBook(id)
			end
			local villes = MarketVilles.villes(false, false)
			expect(MarketVilles.villeDe(villes, carnets, -250, 7150)).to.equal("val_daube")
			expect(MarketVilles.villeDe(villes, carnets, -2950, 5050)).to.equal("brechemoulin")
			-- L'ancienne place de Brèchemoulin n'est plus un marché.
			expect(MarketVilles.villeDe(villes, carnets, 0, 48000)).to.equal(nil)
			expect(data.cityRates).to.equal(nil)
		end)

		it("garde l'ancien profil : anciennes villes et monde local", function()
			expect(MarketVilles.donnees(true)).to.equal(MarketData)
			local carnets = {}
			for _, id in MarketVilles.carnets(true) do
				carnets[id] = true
			end
			expect(carnets.port_de_mareval).to.equal(true)
			local continent = MarketVilles.villes(true, true)
			expect(MarketVilles.villeDe(continent, carnets, 0, 48000)).to.equal("brechemoulin")
			local locale = MarketVilles.villes(true, false)
			expect(MarketVilles.villeDe(locale, carnets, -620, 650)).to.equal("port_de_mareval")
		end)

		it("nomme chaque ville dans les deux langues du marché", function()
			local fr = Loader.load("data", "MarketStrings")
			local en = Loader.load("data", "MarketStringsEn")
			for _, id in MarketTownData.cities do
				expect(fr.has("city_" .. id)).to.equal(true)
				expect(en["city_" .. id]).to.be.ok()
			end
		end)
	end)

	describe("Repères de service", function()
		it("ne pose que ce que les drapeaux allument", function()
			expect(#ServicesVille.reperes(Data, {})).to.equal(0)
			local seuls = ServicesVille.reperes(Data, { coffres = true })
			expect(#seuls).to.equal(#RegionMap.towns)
			for _, repere in seuls do
				expect(repere.tag).to.equal(CoffresData.tag)
			end
		end)

		it("couvre chaque ville, la Tour et toutes les cellules", function()
			local compte = {}
			for _, repere in ServicesVille.reperes(Data, TOUS) do
				compte[repere.tag] = (compte[repere.tag] or 0) + 1
			end
			local villes = #RegionMap.towns
			expect(compte[CoffresData.tag]).to.equal(villes)
			expect(compte[PasseursData.tag]).to.equal(villes)
			expect(compte.PosteDeGarde).to.equal(villes)
			expect(compte.TableauDesPrimes).to.equal(1)
			-- La Tour et le comptoir du Val d'Aube.
			expect(compte.GuichetGuilde).to.equal(2)
			expect(compte.SortieEgout).to.equal(1)
			expect(compte.CellulePrison).to.equal(#PrisonData.cells)
			for _, nom in PrisonData.cells do
				expect(Data.cellules[nom]).to.be.ok()
			end
			local tableau = Data.tour.tableau
			local spot = CrimeData.boardSpot
			expect(
				(tableau[1] - spot.x) ^ 2 + (tableau[3] - spot.z) ^ 2 <= CrimeData.boardRadius ^ 2
			).to.equal(true)
		end)

		it("met chaque point dans sa ville", function()
			for id, ville in Data.villes do
				for _, point in { ville.coffre, ville.passeur, ville.poste } do
					expect(Coffres.townAt(CoffresData.towns, point[1], point[3])).to.equal(id)
				end
			end
		end)

		it("reste au sec et près du sol de la carte", function()
			local relief = Loader.load("logic", "CarteRelief")
				.new((require :: any)("../src/shared/data/carte"))
			for _, repere in ServicesVille.reperes(Data, TOUS) do
				local hauteur, eau = relief.sample(repere.x, repere.z)
				expect(eau).to.equal(nil)
				-- Mareval a son propre relief en terrasses, écrit par son agent.
				if repere.ville ~= "port_de_mareval" then
					expect(math.abs(repere.y - hauteur) < 12).to.equal(true)
				end
			end
		end)

		it("reste hors des bâtiments des plans", function()
			local reperes = ServicesVille.reperes(Data, TOUS)
			local murs = 0
			for _, repere in reperes do
				local id = repere.ville
				local chemin = id and `docs/plans_villes/{id}/plan.json`
				if chemin and fs.isFile(chemin) then
					local plan = json(chemin)
					for _, lot in plan.lots do
						local modele = plan.modeles_a_faire[lot.nom]
						-- La halle de Feuillancre est en hauteur : on passe dessous.
						if modele and id ~= "feuillancre" then
							local a = math.rad(lot.lacet)
							local dx, dz = repere.x - lot.x, repere.z - lot.z
							local u = dx * math.cos(a) - dz * math.sin(a)
							local v = dx * math.sin(a) + dz * math.cos(a)
							local dedans = math.abs(u) < modele.largeur / 2
								and math.abs(v) < modele.profondeur / 2
							assert(not dedans, `{id} {repere.sorte} dans {lot.nom}`)
							murs += 1
						end
					end
				end
			end
			expect(murs > 0).to.equal(true)
			for _, quartier in
				{ "portes", "grand_marche", "faubourg_sud", "faubourg_nord", "enclumes" }
			do
				local plan = json(`art/export/envoi/aureval/plan_{quartier}.json`).plan
				for _, b in plan.batiments do
					for _, repere in reperes do
						local rayon = math.min(b.w, b.d) / 2
						local dedans = (repere.x - b.x) ^ 2 + (repere.z - b.z) ^ 2 < rayon ^ 2
						assert(not dedans, `aureval {repere.sorte} dans {b.modele}`)
					end
				end
			end
		end)

		it("ne double pas une pièce posée par le décor", function()
			local cellule, coffre
			for _, repere in ServicesVille.reperes(Data, TOUS) do
				if repere.sorte == "cellule" and cellule == nil then
					cellule = repere
				elseif repere.sorte == "coffre" and coffre == nil then
					coffre = repere
				end
			end
			local voisin = { { nom = "Autre", x = coffre.x + 50, z = coffre.z } }
			expect(ServicesVille.dejaPose(Data, coffre, voisin)).to.equal(true)
			expect(ServicesVille.dejaPose(Data, coffre, {})).to.equal(false)
			local autreNom = { { nom = "Autre", x = cellule.x, z = cellule.z } }
			expect(ServicesVille.dejaPose(Data, cellule, autreNom)).to.equal(false)
			local memeNom = { { nom = cellule.nom, x = 0, z = 0 } }
			expect(ServicesVille.dejaPose(Data, cellule, memeNom)).to.equal(true)
		end)
	end)
end
