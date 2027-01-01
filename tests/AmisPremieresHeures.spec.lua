--!nocheck
-- Les douze amis des premières heures : chacun existe, est posé là où l'on joue, aime des objets qui existent et
-- qu'on trouve sur place, parle les deux langues, et peut aller jusqu'au dernier palier. Sous Lune seulement.
local HORS_ROBLOX = game == nil

return function()
	if not HORS_ROBLOX then
		return
	end

	local Nouveaux = require("../src/server/amitie/AmitiePremieresHeures")
	local Amitie = require("../src/shared/logic/Amitie")
	local ReputationData = require("../src/shared/data/ReputationData")
	local DataSchema = require("../src/shared/logic/DataSchema")
	local MaterialData = require("../src/shared/data/MaterialData")
	local GatherRegions = require("../src/shared/data/GatherRegions")
	local PecheData = require("../src/shared/data/PecheData")
	local NpcData = require("../src/shared/data/NpcData")
	local NpcValDAube = require("../src/shared/data/NpcValDAube")
	local ValDAube = require("../src/shared/logic/npc/ValDAube")
	local Habitants = require("../src/shared/data/textes/Habitants")
	local Recit = require("../src/shared/data/histoire/Recit")

	-- AmitieData tel que le serveur le charge, avec le drapeau voulu.
	local function amitie(allume)
		local fs = require("@lune/fs")
		local luau = require("@lune/luau")
		return luau.load(fs.readFile("src/server/amitie/AmitieData.lua"), {
			debugName = "AmitieData",
			injectGlobals = true,
			environment = {
				require = function(chemin)
					if string.find(chemin, "ServerConfig", 1, true) then
						return { features = { amisPremieresHeures = allume } }
					end
					return Nouveaux
				end,
			},
		})()
	end

	local function compter(t)
		local n = 0
		for _ in t do
			n += 1
		end
		return n
	end

	-- Matières que l'on ramasse ou pêche dans une région, sans attendre la nuit.
	local function trouvables(region)
		local out = {}
		for _, kind in GatherRegions.regions[region].kinds do
			for _, entry in kind.pool do
				if entry.hours == nil then
					out[entry.id] = true
				end
			end
		end
		local eaux = PecheData.regions[region]
		for _, poisson in if eaux then eaux.fish else {} do
			out[poisson.id] = true
		end
		return out
	end

	local objets, familles = {}, {}
	for _, m in MaterialData.materials do
		objets[m.id] = true
		familles[m.family] = true
	end

	-- Au plus deux phrases : on compte les fins de phrase.
	local function phrases(texte)
		local n = 0
		for _ in string.gmatch(texte .. " ", "[%.!%?]+%s") do
			n += 1
		end
		return n
	end

	describe("amis des premières heures", function()
		it("ne sont là que drapeau allumé, et le compte tient dans le profil", function()
			local eteint, allume = amitie(false), amitie(true)
			expect(compter(Nouveaux)).to.equal(12)
			expect(compter(eteint.people)).to.equal(8)
			expect(compter(allume.people)).to.equal(20)
			expect(compter(allume.people) <= DataSchema.LIMITS.friends).to.equal(true)
			for id in Nouveaux do
				expect(eteint.people[id]).to.equal(nil)
			end
		end)

		it("existent et sont posés au Val d'Aube ou à Hautépine", function()
			local habitants = {}
			for _, h in NpcValDAube.habitants do
				habitants[h.id] = h
			end
			ValDAube.prepare()
			for id, personne in Nouveaux do
				local h = habitants[id]
				if h ~= nil then
					expect(personne.city).to.equal("val_daube")
					for _, heure in { 8, 13, 18 } do
						local lieu = ValDAube.lieuAt(id, heure, "normal")
						assert(
							lieu ~= nil and ValDAube.pointOf(lieu, id) ~= nil,
							id .. " n'est pas posé"
						)
					end
					expect(personne.name.fr).to.equal(Habitants.voix[h.cle].fr.nom)
					expect(personne.name.en).to.equal(Habitants.voix[h.cle].en.nom)
				else
					-- Hautépine : la fiche de la carte est aux anciennes coordonnées, c'est le poste du récit qui pose.
					expect(personne.city).to.equal("hautepine")
					assert(
						NpcData.byId[id] ~= nil and Recit.postes[id] ~= nil,
						id .. " n'est pas posé"
					)
					expect(personne.name.fr).to.equal(NpcData.byId[id].name)
					expect(personne.name.en).to.equal(
						Recit.textes.en["hist_nom_" .. Recit.postes[id].nom]
					)
				end
			end
		end)

		it("aiment des objets réels, qu'on trouve dans leur région", function()
			local regions = { val_daube = "val_d_aube", hautepine = "marches_sylvestres" }
			for id, personne in Nouveaux do
				local surPlace = trouvables(regions[personne.city])
				expect(#personne.loves).to.equal(2)
				expect(personne.loves[1] ~= personne.loves[2]).to.equal(true)
				for _, objet in personne.loves do
					assert(objets[objet], id .. " : objet inconnu " .. objet)
					assert(surPlace[objet], id .. " : introuvable sur place " .. objet)
				end
				for _, refus in personne.dislikes do
					assert(objets[refus] or familles[refus], id .. " : refus inconnu " .. refus)
				end
			end
		end)

		it("attendent, pour les vingt, un moment qu'on peut refaire à volonté", function()
			-- Seuls ces faits de jeu reviennent sans fin et sont émis : monstre, repas à la table du Val, arme forgée.
			local refaisables = { monster = true, shared_fire = true, fine_work = true }
			for id, personne in amitie(true).people do
				assert(
					refaisables[personne.moment],
					id .. " : moment hors d'atteinte " .. personne.moment
				)
				-- Une seule table signale un repas : au Val d'Aube.
				if personne.moment == "shared_fire" then
					expect(personne.city).to.equal("val_daube")
				end
			end
			for _, personne in Nouveaux do
				expect(personne.after).to.equal(nil)
			end
		end)

		it("disent quatre répliques courtes dans les deux langues, à eux seuls", function()
			local vues = {}
			for id, personne in amitie(true).people do
				expect(#personne.scenes).to.equal(4)
				for _, scene in personne.scenes do
					for _, texte in { scene.fr, scene.en } do
						assert(type(texte) == "string" and texte ~= "", id .. " : texte vide")
						assert(not vues[texte], id .. " : réplique en double " .. texte)
						vues[texte] = true
						if Nouveaux[id] ~= nil then
							assert(phrases(texte) <= 2, id .. " : plus de deux phrases : " .. texte)
						end
					end
				end
			end
		end)

		it("peuvent devenir proches, avec deux cadeaux et un moment", function()
			local D = amitie(true)
			for id, personne in Nouveaux do
				local data = { materials = {}, reputation = {}, friendship = {} }
				local contexte = {
					cityAngry = false,
					done = function()
						return false
					end,
				}
				for jour = 1, 20 do
					local at = (20000 + jour) * 86400
					Amitie.talk(ReputationData, D, data, id, at, contexte)
					Amitie.witness(ReputationData, D, data, personne.moment, personne.city, nil, at)
					local objet = personne.loves[jour % 2 + 1]
					Amitie.gift(ReputationData, D, data, id, objet, nil, at, function()
						return true
					end)
					data.materials[objet] = 1
				end
				expect(data.friendship[id]).to.equal(4)
			end
		end)
	end)
end
