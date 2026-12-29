--!nocheck
-- Monstres de la première génération : aucune espèce retirée ne sort du bestiaire, des repaires ni des donjons,
-- et aucun de leurs fichiers ne se charge hors de l'ancien monde (data/monstres/retires).
local HORS_ROBLOX = game == nil
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local function monstres(nom)
	if game ~= nil then
		return (require :: any)(game:GetService("ReplicatedStorage").Shared.data.monstres[nom])
	end
	return (require :: any)("../src/shared/data/monstres/" .. nom)
end

local Retires = monstres("retires")
local Premiere = monstres("premiere_generation")
local Remplacements = monstres("remplacements")
local Catalogue = monstres("catalogue")
local Bestiary = Loader.load("data", "Bestiary")
local Continent = Loader.load("data", "ContinentData")
local Spawning = Loader.load("logic", "Spawning")
local Repaires = Loader.load("data", "ReperesMonstresData")
local Rooms = Loader.load("logic", "DungeonRooms")
local ModelesV2 = Loader.load("data", "MonsterModelIdsV2")

local function compter(t)
	local n = 0
	for _ in t do
		n += 1
	end
	return n
end

-- Toutes les espèces demandées par toutes les régions, sur beaucoup de graines.
local function tirees()
	local spawning = Spawning.new(Bestiary, Continent)
	local vues = {}
	for _, zone in Bestiary.zones do
		for graine = 1, 3000 do
			local apparition = spawning.roll(zone.id, graine)
			if apparition then
				vues[apparition.species.id] = true
			end
		end
		for _, apparition in spawning.bosses(zone.id) do
			vues[apparition.species.id] = true
		end
	end
	return vues
end

return function()
	describe("Monstres retirés", function()
		it("compte les 210 espèces, dont 203 avec un remplaçant prévu", function()
			local prevus = 0
			for id in Premiere do
				if Remplacements.modeles[id] then
					prevus += 1
				end
			end
			expect(compter(Premiere)).to.equal(210)
			expect(prevus).to.equal(203)
		end)

		if HORS_ROBLOX then
			it("suit docs/analyse/MONSTRES.csv, groupe « retire »", function()
				local fs = require("@lune/fs")
				local n = 0
				for ligne in string.gmatch(fs.readFile("docs/analyse/MONSTRES.csv"), "[^\n]+") do
					local id, groupe = string.match(ligne, "^([%w_]+),%a+,([^,]+),")
					if groupe == "retire" then
						expect(Premiere[id]).to.equal(true)
						n += 1
					end
				end
				expect(n).to.equal(compter(Premiere))
			end)

			it("fait filtrer les vagues par l'hôte des donjons", function()
				local fs = require("@lune/fs")
				local hote = fs.readFile("src/server/services/DungeonLocalHost.lua")
				expect(string.find(hote, "Retires.trier(event.foes", 1, true) ~= nil).to.equal(true)
			end)
		end

		it("garde une espèce retirée tant que son nouveau modèle n'est pas prêt", function()
			local ancien, modele = "chouette_grise", Remplacements.modeles.chouette_grise
			expect(Retires.retiree(ancien, "val_daube")).to.equal(true)
			expect(Retires.retiree(ancien, "ancien")).to.equal(false)
			local avant = Remplacements.prets[modele]
			Remplacements.prets[modele] = true
			local revenue = Retires.retiree(ancien, "val_daube")
			Remplacements.prets[modele] = avant
			expect(revenue).to.equal(false)
			-- Sans remplaçant : toujours retirée.
			expect(Retires.retiree("wyrm_de_la_faille", "tranche")).to.equal(true)
		end)

		it("ne fait sortir aucune espèce retirée du catalogue, région par région", function()
			local vues = tirees()
			for id in Catalogue do
				if Retires.retiree(id) then
					expect(vues[id]).to.equal(nil)
				end
			end
			for id in vues do
				expect(Retires.retiree(id)).to.equal(false)
			end
			expect(next(vues) ~= nil).to.equal(true)
		end)

		it("garde les fiches des espèces retirées pour les quêtes et le butin", function()
			local spawning = Spawning.new(Bestiary, Continent)
			for id in Premiere do
				expect(spawning.species(id) ~= nil).to.equal(true)
				expect(Catalogue[id] ~= nil).to.equal(true)
			end
		end)

		it("n'a aucune espèce retirée dans les repaires", function()
			for _, region in Repaires.regions do
				for _, id in region.especes do
					expect(Retires.retiree(id)).to.equal(false)
				end
			end
		end)

		it("ne fait sortir aucune espèce retirée des donjons, boss compris", function()
			local donjons = { Loader.load("data", "donjons/CaveQuiRespire") }
			if HORS_ROBLOX then
				table.insert(donjons, require("../src/server/donjons/SouterrainsDeLaSylve"))
				table.insert(donjons, require("../src/server/donjons/GaleriesDuPhare"))
			end
			for _, def in donjons do
				expect(Retires.retiree(def.boss.species)).to.equal(false)
				for _, salle in def.rooms do
					for _, vague in Rooms.waves(salle, 1, 0.5, 5) do
						local gardes, refuses = Retires.trier(vague)
						expect(#gardes + #refuses).to.equal(#vague)
						for _, ennemi in gardes do
							expect(Retires.retiree(ennemi.species)).to.equal(false)
						end
					end
				end
			end
		end)

		it("ne charge les fichiers de première génération que dans l'ancien monde", function()
			expect(Retires.chargementPermis("ancien")).to.equal(true)
			for _, profil in { "balade", "val_daube", "tranche" } do
				expect(Retires.chargementPermis(profil)).to.equal(false)
			end
		end)

		it("reconnaît un gabarit de première génération resté dans la place", function()
			local function avec(attributs)
				return function(nom)
					return attributs[nom]
				end
			end
			expect(Retires.gabaritAncien("chouette_grise", avec({}), "tranche")).to.equal(true)
			expect(Retires.gabaritAncien("gelatin", avec({}), "tranche")).to.equal(true)
			expect(Retires.gabaritAncien("gelatin", avec({ ModeleV2 = true }), "tranche")).to.equal(
				false
			)
			expect(Retires.gabaritAncien("chouette_grise", avec({ Bestiaire = "x" }), "tranche")).to.equal(
				false
			)
			expect(Retires.gabaritAncien("cerf_celeste", avec({}), "tranche")).to.equal(false)
			expect(Retires.gabaritAncien("chouette_grise", avec({}), "ancien")).to.equal(false)
		end)

		it("a un modèle v2 prévu pour chacune des 8 espèces du Val d'Aube", function()
			for _, id in Repaires.regions.val_d_aube.especes do
				expect(ModelesV2.especes[id] ~= nil).to.equal(true)
			end
		end)
	end)
end
