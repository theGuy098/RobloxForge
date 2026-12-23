--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Bestiary = Loader.load("data", "Bestiary")
-- camps_supplementaires et catalogue sont dans shared/data/monstres : le Loader ne descend pas d'un niveau.
local Camps, Catalogue
if game ~= nil then
	local dossier = game:GetService("ReplicatedStorage"):WaitForChild("Shared").data.monstres
	Camps = require(dossier.camps_supplementaires)
	Catalogue = require(dossier.catalogue)
else
	Camps = require("../src/shared/data/monstres/camps_supplementaires")
	Catalogue = require("../src/shared/data/monstres/catalogue")
end

-- Gabarits livrés : art/export/monstres.json sous Lune (clé « Monstre_<id> »), absent dans Studio.
local gabarits = nil
if game == nil then
	local fs = (require :: any)("@lune/fs")
	local serde = (require :: any)("@lune/serde")
	gabarits = serde.decode("json", fs.readFile("art/export/monstres.json"))
end

local function zoneDe(id)
	for _, zone in Bestiary.zones do
		for _, espece in zone.species do
			if espece.id == id then
				return zone, espece, false
			end
		end
		for _, boss in zone.bosses do
			if boss.id == id then
				return zone, boss, true
			end
		end
	end
	return nil, nil, false
end

return function()
	describe("camps supplémentaires", function()
		it("il y en a au moins six et chaque camp a des valeurs sensées", function()
			expect(#Camps.camps >= 6).to.equal(true)
			for _, camp in Camps.camps do
				expect(camp.count >= 1 and camp.count <= 10).to.equal(true)
				expect(camp.radius >= 25 and camp.radius <= 60).to.equal(true)
			end
		end)

		it("chaque espèce existe dans le bestiaire, dans la zone annoncée", function()
			for _, camp in Camps.camps do
				local zone, _, estBoss = zoneDe(camp.species)
				expect(zone ~= nil).to.equal(true)
				expect(zone.id).to.equal(camp.zone)
				expect(estBoss).to.equal(camp.boss == true)
			end
		end)

		it("le niveau du camp est dans les niveaux de sa zone", function()
			for _, camp in Camps.camps do
				local zone = zoneDe(camp.species)
				local erreur = camp.species .. " niveau " .. camp.level .. " hors de " .. zone.id
				expect(
					if camp.level >= zone.minLevel and camp.level <= zone.maxLevel
						then "ok"
						else erreur
				).to.equal("ok")
			end
		end)

		it(
			"chaque espèce a un gabarit (variante agrandie : celui de l'espèce d'origine)",
			function()
				for _, camp in Camps.camps do
					local _, entree = zoneDe(camp.species)
					local source = entree.variantOf or camp.species
					expect(Catalogue[source] ~= nil).to.equal(true) -- animations et morphotype
					if gabarits then
						expect(gabarits["Monstre_" .. source] ~= nil).to.equal(true)
					end
				end
			end
		)

		it("les niveaux croissent avec la distance à Anse, sans doublon d'espèce", function()
			local vus = {}
			for i, camp in Camps.camps do
				expect(vus[camp.species]).to.equal(nil)
				vus[camp.species] = true
				if i > 1 then
					expect(camp.distance > Camps.camps[i - 1].distance).to.equal(true)
					expect(camp.level >= Camps.camps[i - 1].level).to.equal(true)
				end
			end
		end)

		it(
			"le serveur connaît chaque camp : apparence, effets, noms français et anglais",
			function()
				local WorldData, Strings, StringsEn
				local source = nil
				if game ~= nil then
					local shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
					WorldData = require(shared.data.WorldData)
					Strings = require(shared.data.Strings)
					StringsEn = require(shared.data.StringsEn)
				else
					WorldData = require("../src/shared/data/WorldData")
					Strings = require("../src/shared/data/Strings")
					StringsEn = require("../src/shared/data/StringsEn")
					source = (require :: any)("@lune/fs").readFile(
						"src/server/services/WorldService.lua"
					)
				end
				for _, camp in Camps.camps do
					local cle = "monster_" .. camp.species
					local look = WorldData.monsters[cle]
					expect(look ~= nil).to.equal(true)
					expect(#look.size).to.equal(3)
					expect(#look.color).to.equal(3)
					expect(Strings.has(cle)).to.equal(true)
					expect(type(StringsEn[cle])).to.equal("string")
					if source then
						expect(
							string.find(source, cle .. ' = "' .. camp.species .. '"', 1, true)
								~= nil
						).to.equal(true)
					end
				end
			end
		)
	end)
end
