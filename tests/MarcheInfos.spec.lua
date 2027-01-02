--!nocheck
-- Marché des informations : la vérité vendue, le carnet, les plafonds et le service. Ne tourne que sous Lune.
local function eq(a, b)
	assert(a == b, tostring(a) .. " ~= " .. tostring(b))
end

local ServerConfig = require("../src/shared/data/ServerConfig")
local Data = require("../src/shared/data/MarcheInfosData")
local DecouvertesData = require("../src/shared/data/DecouvertesData")
local RiftData = require("../src/shared/data/RiftData")
local Routes = require("../src/shared/data/carte/Routes")
local ServicesVilleData = require("../src/shared/data/ServicesVilleData")
local Textes = require("../src/shared/data/textes/MarcheInfos")
local Logic = require("../src/shared/logic/MarcheInfos")
local Rift = require("../src/shared/logic/Rift")
local Wind = require("../src/shared/logic/Wind")
local WorldEventFlow = require("../src/shared/logic/WorldEventFlow")
local Faux = require("./support/FauxServeur")

local NOW = 1800000000

-- Une ouverture de faille dont le cœur est près d'une route.
local function roadRift()
	for i = 0, 200 do
		local opening = Rift.current(NOW + i * RiftData.WEEK / 3)
		local info = Logic.route(opening.start + 60, Routes, { rifts = true, hazards = false })
		if info ~= nil then
			return opening, info
		end
	end
	return nil, nil
end

return function()
	if game ~= nil then
		return
	end
	describe("MarcheInfos : la vérité et le carnet", function()
		it("a tous ses textes dans les deux langues", function()
			for key in Textes.fr do
				eq(Textes.en[key] ~= nil, true)
			end
			for _, boss in WorldEventFlow.bosses do
				eq(Textes.fr["info_boss_" .. boss.id] ~= nil, true)
			end
			for _, genre in Data.genres do
				eq(Data.prix[genre] > 0, true)
				eq(Textes.fr["info_nom_" .. genre] ~= nil, true)
			end
		end)

		it("dit le boss dehors, ou le prochain s'il est abattu", function()
			local def = WorldEventFlow.bosses[1]
			local start = math.floor(NOW / 86400) * 86400 + 86400 + def.offset
			local open = Logic.boss(start + 5, nil)
			eq(open.ouvert, true)
			eq(open.boss, def.id)
			eq(open.region, "val_d_aube")
			local after = Logic.boss(start + 30, function(id)
				return if id == def.id then start + 10 else nil
			end)
			eq(after.ouvert and after.boss == def.id, false)
			eq(after.fin > start + 30, true)
		end)

		it("ne donne jamais un lieu déjà trouvé", function()
			local first = DecouvertesData.lieux[1]
			local profile = { decouvertes = { [first.id] = true } }
			local info = Logic.lieu(NOW, profile, first.x, first.z)
			eq(info.lieu ~= first.id, true)
			eq(Textes.fr["info_cap_" .. info.cap] ~= nil, true)
			eq(Logic.cap(0, -10), "n")
			eq(Logic.cap(10, 0), "e")
			for _, lieu in DecouvertesData.lieux do
				profile.decouvertes[lieu.id] = true
			end
			eq(Logic.lieu(NOW, profile, 0, 0), nil)
			eq(Logic.lieu(NOW, { decouvertes = "abîmé" }, 0, 0), nil)
		end)

		it("ne dit une route que quand un danger est là", function()
			local opening, info = roadRift()
			eq(info ~= nil, true)
			eq(info.cause, "faille")
			eq(info.fin, opening.start + RiftData.DURATION)
			local calm = opening.start - RiftData.SIGN_SECONDS - 100
			while Wind.storm(calm) do
				calm -= 100
			end
			eq(Logic.route(calm, Routes, { rifts = true, hazards = true }), nil)
			local none = { rifts = false, hazards = false }
			eq(Logic.route(opening.start + 60, Routes, none), nil)
		end)

		it("refuse sans rien prendre, et tient les plafonds", function()
			local profile = {}
			local book = Logic.carnet(profile, NOW)
			local info = { fin = NOW + 100 }
			eq(Logic.acheter(book, "boss", 1000, nil), "rien")
			eq(Logic.acheter(book, "boss", 10, info), "ecus")
			eq(Logic.acheter(book, "avenir", 1000, info), "genre")
			eq(book.achats, 0)
			eq(Logic.acheter(book, "boss", 1000, info), nil)
			eq(Logic.acheter(book, "boss", 1000, info), "deja")
			book.achats = Data.maxAchatsJour
			eq(Logic.acheter(book, "lieu", 1000, info), "plafond")
			book = Logic.carnet(profile, NOW + 86400)
			eq(book.achats, 0)
			eq(book.infos.boss, nil)
			eq(Logic.carnet({ marcheInfos = 3 }, NOW), nil)
		end)

		it("ne rachète un témoignage qu'une fois, jusqu'au plafond", function()
			local profile = { decouvertes = {} }
			for i = 1, 10 do
				profile.decouvertes[DecouvertesData.lieux[i].id] = true
			end
			local book = Logic.carnet(profile, NOW)
			local paid, sold = 0, {}
			for _, sale in Logic.ventes(book, profile) do
				local ecus = Logic.vendre(book, profile, sale.cle)
				if ecus ~= nil then
					paid += ecus
					table.insert(sold, sale.cle)
				end
			end
			eq(paid <= Data.maxGainsJour, true)
			eq(paid > 0, true)
			local again, reason = Logic.vendre(book, profile, sold[1])
			eq(again, nil)
			eq(reason, "inconnu")
		end)

		it("ne compte une faille vue que si le joueur y était", function()
			local opening = roadRift()
			local x, z = Rift.center(opening)
			local profile = {}
			local book = Logic.carnet(profile, opening.start + 60)
			eq(Logic.voirFaille(book, opening.start + 60, x + 5000, z), false)
			eq(Logic.voirFaille(book, opening.start - 60, x, z), false)
			eq(Logic.voirFaille(book, opening.start + 60, x, z), true)
			eq(Logic.voirFaille(book, opening.start + 90, x, z), false)
			local cle = "faille:" .. opening.id
			eq(Logic.vendre(book, profile, cle), Data.rachat.faille)
			eq(Logic.vendre(book, profile, cle), nil)
		end)
	end)

	describe("MarcheInfos : le service", function()
		local function run(flag, body)
			local features = ServerConfig.features
			local before = { features.marcheInfos, features.decouvertes }
			features.marcheInfos, features.decouvertes = flag, true
			local ok, err = pcall(function()
				local monde = Faux.monde({
					doubles = {
						ProgressionService = {
							grant = function() end,
							pushInitial = function() end,
						},
					},
				})
				local service = monde.service("MarcheInfosService")
				service.start({
					shortage = function()
						return "material:fer", 12
					end,
					lastKill = function()
						return nil
					end,
					routes = Routes,
				})
				body(monde)
			end)
			features.marcheInfos, features.decouvertes = before[1], before[2]
			if not ok then
				error(err, 0)
			end
		end

		it("drapeau éteint : rien n'est posé", function()
			run(false, function(monde)
				eq(monde.workspace:FindFirstChild("Informateurs"), nil)
			end)
		end)

		it("vend près de l'informateur seulement, et débite une fois", function()
			run(true, function(monde)
				local profil = Faux.profil(10, { ecus = 500 })
				local joueur = monde.joueur(7, profil, 0, 0, 0)
				monde.personnage(joueur, 0, 5, 0)
				local reply = monde.appelle(joueur, "MarcheInfosAction", "acheter", "matiere")
				eq(reply.raison, "loin")
				eq(profil.ecus, 500)
				local at = ServicesVilleData.villes.val_daube.coffre
				monde.personnage(
					joueur,
					at[1] + Data.decalage.x,
					at[2] + 3,
					at[3] + Data.decalage.z
				)
				reply = monde.appelle(joueur, "MarcheInfosAction", "acheter", "matiere")
				eq(reply.ok, true)
				eq(profil.ecus, 500 - Data.prix.matiere)
				eq(reply.etat.infos.matiere.objet, "material:fer")
				reply = monde.appelle(joueur, "MarcheInfosAction", "acheter", "matiere")
				eq(reply.raison, "deja")
				eq(profil.ecus, 500 - Data.prix.matiere)
			end)
		end)
	end)
end
