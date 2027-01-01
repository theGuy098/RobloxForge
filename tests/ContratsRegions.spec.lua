--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Catalogue = Loader.load("data", "contrats/Catalogue")
local ContratsRegions = Loader.load("logic", "ContratsRegions")
local ContratsData = Loader.load("data", "ContratsData")
local Contrats = Loader.load("logic", "Contrats")
local Rangs = Loader.load("logic", "Rangs")
local GameEventMap = Loader.load("logic", "GameEventMap")
local RegionMap = Loader.load("data", "RegionMap")
local ProgressionData = Loader.load("data", "ProgressionData")
local Progression = Loader.load("logic", "Progression")
local Carte = Loader.load("data", "carte")
local CarteRelief = Loader.load("logic", "CarteRelief")
local Textes = Loader.load("data", "textes/ContratsRegions")
local Guilde = Loader.load("data", "textes/Guilde")
local Routes = Loader.load("data", "ReperesMonstresRoutes")
local Cote = Loader.load("data", "ReperesMonstresCote")

local function charger(module)
	if game ~= nil then
		local serveur = game:GetService("ServerScriptService"):WaitForChild("Server")
		return (require :: any)(serveur.donjons[module])
	end
	return (require :: any)(`../src/server/donjons/{module}`)
end

local NIVEAU_MAX = 0
for _, region in RegionMap.regions do
	NIVEAU_MAX = math.max(NIVEAU_MAX, region.maxLevel)
end

local DONJONS = {
	souterrains_de_la_sylve = "SouterrainsDeLaSylve",
	galeries_du_phare = "GaleriesDuPhare",
	marais_des_noyes = "MaraisDesNoyes",
	kourgane_du_premier_khan = "KourganeDuPremierKhan",
	archives_ensablees = "ArchivesEnsablees",
	col_gele = "ColGele",
	temple_colosse = "TempleColosse",
	faille_d_ardent = "FailleDArdent",
	enclume_fendue = "EnclumeFendue",
}

-- Matières que les gisements d'une région savent donner.
local function gisements(region)
	local fichiers = {
		steppes_d_ocre = "SteppesOcre",
		mer_de_sable = "MerDeSable",
		couronne_blanche = "CouronneBlanche",
		verte_demesure = "VerteDemesure",
		terres_de_braise = "TerresDeBraise",
		confins_brises = "ConfinsBrises",
	}
	local table_
	if fichiers[region] then
		table_ = Loader.load("data", `recolte/{fichiers[region]}`)
	else
		table_ = Loader.load("data", "GatherRegions").regions[region]
	end
	local connues = {}
	for _, sorte in table_.kinds do
		for _, entree in sorte.pool do
			connues[entree.id] = true
		end
	end
	return connues
end

local tout = function()
	return true
end
local rien = function()
	return false
end

-- `installer` complète le module sur place (ses fonctions internes passent par lui) : on le remet comme avant
-- après chaque essai pour ne rien changer aux autres fichiers d'essais.
local avant = table.clone(Contrats)

local function retirer()
	for cle in table.clone(Contrats) do
		Contrats[cle] = avant[cle]
	end
end

local function installer(actif)
	retirer()
	ContratsRegions.installer(Contrats, actif)
	return Contrats
end

local function carnet(C, jour)
	local c = Rangs.lire({ storyFlags = {} })
	c.rang = 6
	C.auJour(c, jour)
	return c
end

-- Le fait que le jeu émet, passé par la vraie table de correspondance.
local function emettre(C, c, nom, charge)
	local plan = assert(GameEventMap.plan(nom, charge), "fait refusé")
	local change = false
	for _, signal in plan.quests do
		change = C.fait(c, signal.name, signal.payload, 12) or change
	end
	return change
end

local function terminer(C, c, contrat)
	if contrat.genre == "donjon" or contrat.genre == "boss" then
		emettre(C, c, "dungeonCleared", { target = contrat.donjon })
	elseif contrat.vie == "chasse" then
		for _ = 1, contrat.quantite do
			emettre(C, c, "monsterKilled", { species = contrat.cible })
		end
	elseif contrat.vie == "recolte" then
		local materiau = next(contrat.accepte)
		emettre(C, c, "resourceGathered", { target = materiau, amount = contrat.quantite })
	else
		for _, lieu in contrat.lieux do
			emettre(C, c, "placeReached", { target = lieu, first = false })
		end
	end
end

return function()
	-- Le module Contrats est remis comme avant après chaque essai, même en échec.
	local function essai(nom, corps)
		it(nom, function()
			local ok, err = pcall(corps)
			retirer()
			assert(ok, err)
		end)
	end

	describe("contrats des régions : données", function()
		essai("donne au moins douze contrats à chacune des neuf régions", function()
			expect(#Catalogue.regions).to.equal(9)
			local vues = {}
			for _, contrat in ContratsRegions.tous do
				vues[contrat.region] = (vues[contrat.region] or 0) + 1
			end
			for _, region in Catalogue.regions do
				expect((vues[region.region] or 0) >= 12).to.equal(true)
			end
			for _, region in RegionMap.regions do
				if region.id ~= "val_d_aube" then
					expect(vues[region.id]).to.be.ok()
				end
			end
		end)

		essai("reste dans les niveaux de la région, les durées et les tranches", function()
			local bornes = {}
			for _, region in RegionMap.regions do
				bornes[region.id] = region
			end
			for _, contrat in ContratsRegions.tous do
				local b = bornes[contrat.region]
				expect(contrat.niveau >= b.minLevel and contrat.niveau <= b.maxLevel).to.equal(true)
				expect(contrat.palier).to.be.ok()
				assert(contrat.minutes >= 5 and contrat.minutes <= 15, contrat.code .. " : durée")
				expect(contrat.quantite >= 1).to.equal(true)
				if contrat.donjon then
					local def = Catalogue.donjons[contrat.donjon]
					assert(
						Catalogue.tranches[contrat.palier - 3] >= def.niveau,
						contrat.code .. " : tranche ouverte avant le donjon"
					)
				end
			end
		end)

		essai("ne cite que des bêtes, des matières, des lieux et des donjons connus", function()
			local sauvages = {}
			for _, zone in Cote.zones do
				for _, id in zone.especes do
					sauvages[id] = "repairesCote"
				end
			end
			for _, zone in Routes.zones do
				if zone.drapeau == "repairesSylve" then
					for _, id in zone.especes do
						sauvages[id] = "repairesSylve"
					end
				end
			end
			for id, module in DONJONS do
				local donjon = charger(module)
				expect(donjon.id).to.equal(id)
				expect(donjon.levelMin).to.equal(Catalogue.donjons[id].niveau)
			end
			for numero, region in Catalogue.regions do
				local matieres = gisements(region.region)
				for index, row in ipairs(region) do
					local code = Catalogue.code(numero, index)
					local genre, cible = row[1], row[3]
					if genre == "chasse" and row.donjon then
						local donjon = charger(DONJONS[row.donjon])
						expect(donjon.region).to.equal(region.region)
						local nombre = 0
						for _, salle in donjon.story do
							for _, vague in donjon.rooms[salle].waves or {} do
								if vague[1] == cible then
									nombre += vague[2]
								end
							end
						end
						assert(
							nombre >= ContratsRegions.ennemisDonjon,
							code .. " : trop rare " .. cible
						)
					elseif genre == "chasse" then
						assert(
							sauvages[cible] == region.monde,
							code .. " : bête absente " .. cible
						)
					elseif genre == "recolte" then
						expect(#region.lots[cible] > 0).to.equal(true)
						for _, materiau in ipairs(region.lots[cible]) do
							assert(matieres[materiau], code .. " : aucun gisement " .. materiau)
						end
					elseif genre == "livraison" or genre == "exploration" then
						for _, lieu in cible do
							assert(ContratsRegions.lieux[lieu], code .. " : lieu inconnu " .. lieu)
							expect(ContratsData.lieuxReserves[lieu]).to.equal(nil)
						end
						if genre == "livraison" then
							expect(#cible).to.equal(2)
						end
					else
						expect(charger(DONJONS[cible]).region).to.equal(region.region)
					end
				end
			end
		end)

		essai("demande des lieux au sec, qu'on atteint à pied dans la durée", function()
			local relief = CarteRelief.new(Carte)
			local permis = {}
			for _, source in { RegionMap.towns, RegionMap.places } do
				for _, lieu in source do
					permis[lieu.id] = lieu
				end
			end
			for _, region in Catalogue.regions do
				for _, row in ipairs(region) do
					if row[1] == "livraison" or row[1] == "exploration" then
						local metres = ContratsRegions.trajet(region.base, row[3])
						local minutes = metres / ContratsRegions.marche / 60
						assert(
							minutes <= 15,
							region.region .. " : trop loin, " .. tostring(minutes)
						)
						for _, nom in row[3] do
							local lieu = permis[nom]
							expect(lieu.region).to.equal(region.region)
							expect(lieu.kind ~= "secret" and lieu.kind ~= "donjon_facultatif").to.equal(
								true
							)
							local sec = false
							local rayon = lieu.radius or ContratsData.visite.rayon
							for dx = -1, 1 do
								for dz = -1, 1 do
									local x, z =
										lieu.x + dx * rayon * 0.6, lieu.z + dz * rayon * 0.6
									local _, eau = relief.sample(x, z)
									sec = sec or eau == nil
								end
							end
							assert(sec, nom .. " : sous l'eau")
						end
					end
				end
			end
		end)

		essai("a ses textes dans les deux langues, sans doublon avec la Tour", function()
			for cle in Textes.fr do
				expect(Textes.en[cle]).to.be.ok()
				expect(Guilde.fr[cle]).to.equal(nil)
			end
			for _, contrat in ContratsRegions.tous do
				for _, pack in { "fr", "en" } do
					local function a(cle)
						assert(Textes[pack][cle] or Guilde[pack][cle], "texte manquant : " .. cle)
					end
					a(`contrat_{contrat.vie}_{contrat.texte}`)
					a(`contrat_pour_{contrat.vie}_{contrat.role}`)
					a(`role_{contrat.role}`)
					if contrat.vie == "exploration" then
						for _, lieu in contrat.lieux do
							a("lieu_" .. lieu)
						end
					elseif contrat.vie == "chasse" then
						a("bete_" .. contrat.cible)
					else
						a("lot_" .. contrat.cible)
					end
				end
			end
		end)
	end)

	describe("contrats des régions : tableau et faits de jeu", function()
		essai("laisse le Val tel quel sous le niveau 21", function()
			local paliers = {}
			for niveau = 1, 20 do
				paliers[niveau] = Contrats.palierDe(niveau)
			end
			local b = Contrats.tableau(20816, 3)
			local C = installer(tout)
			for niveau = 1, 20 do
				expect(C.palierDe(niveau)).to.equal(paliers[niveau])
			end
			local a = C.tableau(20816, 3)
			expect(#a).to.equal(#b)
			for index, contrat in a do
				expect(contrat.id).to.equal(b[index].id)
			end
		end)

		essai("propose du travail de région à chaque niveau jusqu'au maximum", function()
			local C = installer(tout)
			for niveau = 21, NIVEAU_MAX do
				local palier = C.palierDe(niveau)
				local regions, vies, sujets = 0, {}, {}
				for _, contrat in C.tableau(20816, palier) do
					vies[contrat.vie] = true
					if contrat.region then
						regions += 1
						assert(contrat.niveau >= 21, "contrat du Val compté")
						if contrat.donjon then
							expect(niveau >= Catalogue.donjons[contrat.donjon].niveau).to.equal(
								true
							)
						end
						if contrat.genre == "donjon" or contrat.genre == "boss" then
							expect(sujets[contrat.donjon]).to.equal(nil)
							sujets[contrat.donjon] = true
						end
					end
				end
				assert(regions >= 4, "trop peu au niveau " .. niveau .. " : " .. regions)
				for _, vie in ContratsData.vies do
					assert(vies[vie], vie .. " absente au niveau " .. niveau)
				end
			end
		end)

		essai("termine et paie chaque contrat avec les faits du jeu", function()
			local C = installer(tout)
			local restant = {}
			for _, contrat in ContratsRegions.tous do
				restant[contrat.code] = true
			end
			for jour = 20816, 20916 do
				for palier = 4, 3 + #Catalogue.tranches do
					for _, contrat in C.tableau(jour, palier) do
						if restant[contrat.code] then
							local c = carnet(C, jour)
							local ok, raison = C.prendre(c, contrat.id, NIVEAU_MAX, 0)
							assert(ok, contrat.code .. " : " .. tostring(raison))
							terminer(C, c, contrat)
							local fini, refus, paie = C.rendre(c, contrat.id, 3600)
							assert(fini, contrat.code .. " non terminable : " .. tostring(refus))
							expect(paie.xp > 0 and paie.ecus > 0).to.equal(true)
							restant[contrat.code] = nil
						end
					end
				end
			end
			expect(next(restant)).to.equal(nil)
		end)

		essai("livre dans l'ordre : l'arrivée ne compte pas avant le départ", function()
			local C = installer(tout)
			for jour = 20816, 20916 do
				for _, contrat in C.tableau(jour, 4) do
					if contrat.genre == "livraison" then
						local c = carnet(C, jour)
						C.prendre(c, contrat.id, 25, 0)
						expect(emettre(C, c, "placeReached", { target = contrat.lieux[2] })).to.equal(
							false
						)
						expect(emettre(C, c, "placeReached", { target = contrat.lieux[1] })).to.equal(
							true
						)
						expect(C.pret(contrat, c.enCours[1].fait)).to.equal(false)
						emettre(C, c, "placeReached", { target = contrat.lieux[2] })
						expect(C.pret(contrat, c.enCours[1].fait)).to.equal(true)
						return
					end
				end
			end
			error("aucune livraison au tableau")
		end)

		essai("ne propose rien d'infaisable quand les drapeaux sont éteints", function()
			local C = installer(rien)
			for niveau = 21, 200, 5 do
				local liste = C.tableau(20816, C.palierDe(niveau))
				expect(#liste > 0).to.equal(true)
				for _, contrat in liste do
					expect(contrat.region).to.equal(nil)
				end
			end
		end)

		essai("fait suivre tous les lieux demandés, sans reprendre un nom déjà connu", function()
			local C = installer(tout)
			local suivis = {}
			for _, repere in C.reperes() do
				expect(suivis[repere.id]).to.equal(nil)
				suivis[repere.id] = true
			end
			for _, contrat in ContratsRegions.tous do
				if contrat.genre == "livraison" or contrat.genre == "exploration" then
					for _, id in contrat.lieux do
						expect(suivis[id]).to.equal(true)
					end
				end
			end
		end)
	end)

	describe("contrats des régions : gain à l'heure", function()
		essai("ne paie pas plus vite que le rythme permis, ni bien moins que le combat", function()
			local C = installer(tout)
			local progression = Progression.new(ProgressionData.xp)
			-- Dix heures de travail au contrat, sans voyage compté : ce que paient le contrat et l'activité.
			for index, borne in Catalogue.tranches do
				local palier = 3 + index
				local minutes, gagne = 0, 0
				local jour, horloge = 20816, 0
				while minutes < 600 do
					for _, contrat in C.tableau(jour, palier) do
						if contrat.region then
							local c = carnet(C, jour)
							C.prendre(c, contrat.id, 200, horloge)
							terminer(C, c, contrat)
							-- Un donjon dure 15 à 25 minutes (Reglages) ; le reste dure ce qu'il annonce.
							local duree = if contrat.donjon then 20 else contrat.minutes
							horloge += duree * 60
							local _, _, paie = C.rendre(c, contrat.id, horloge)
							local paye = paie.xp / progression.xpPerMinute(contrat.niveau)
							local deja = contrat.minutes - C.minutesPayees(contrat)
							if contrat.donjon then
								deja = duree
							end
							minutes += duree
							gagne += paye + deja
						end
					end
					jour += 1
				end
				local rythme = gagne / minutes
				assert(
					rythme >= 0.75 and rythme <= ContratsData.rythmeMax,
					"tranche " .. borne .. " : " .. rythme
				)
			end
		end)
	end)
end
