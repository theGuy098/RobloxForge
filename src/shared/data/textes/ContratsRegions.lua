--!strict
-- Textes des contrats des régions (drapeau `contratsRegions`), tirés de data/contrats pour la page de la Tour.
-- Mêmes clés que textes/Guilde : contrat_<vie>_<code>, contrat_pour_<vie>_<rôle>, role_, lot_, lieu_, bete_.

local Bestiary = require("../Bestiary")
local NomsMonstres = require("../noms/NomsMonstres")
local RegionMap = require("../RegionMap")
local Catalogue = require("../contrats/Catalogue")
local Guilde = require("./Guilde")

local fr: { [string]: string } = {}
local en: { [string]: string } = {}

-- Les clés déjà écrites dans textes/Guilde (bêtes du Val) restent chez elle.
local function mot(cle: string, francais: string, anglais: string)
	if Guilde.fr[cle] == nil then
		fr[cle], en[cle] = francais, anglais
	end
end

local especes: { [string]: string } = {}
for _, zone in Bestiary.zones :: any do
	for _, liste in { zone.species, zone.bosses } do
		for _, espece in liste do
			especes[espece.id] = espece.name
		end
	end
end

local noms: { [string]: string } = {}
for _, source in { RegionMap.towns :: { any }, RegionMap.places :: { any } } do
	for _, lieu in source do
		noms[lieu.id] = lieu.name
	end
end

local VIES = {
	chasse = "chasse",
	boss = "chasse",
	recolte = "recolte",
	livraison = "exploration",
	exploration = "exploration",
	donjon = "exploration",
}

for id, def in Catalogue.donjons do
	mot(
		"lieu_donjon_" .. id,
		`{def.fr}, jusqu'à la dernière salle`,
		`{def.en}, to the last chamber`
	)
	mot("bete_maitre_" .. id, `le maître du donjon ({def.fr})`, `the dungeon's master ({def.en})`)
end

for numero, region in Catalogue.regions do
	for index, row in ipairs(region) do
		local code = Catalogue.code(numero, index)
		local genre, cible = row[1], row[3]
		local vie = VIES[genre]
		mot(`contrat_{vie}_{code}`, row.fr[1], row.en[1])
		mot(`contrat_pour_{vie}_r_{code}`, row.fr[2], row.en[2])
		mot("role_r_" .. code, row.q[1], row.q[2])
		if genre == "chasse" then
			local nom = especes[cible]
			mot("bete_" .. cible, nom, (NomsMonstres :: any)[nom] or nom)
		elseif genre == "recolte" then
			local lot = region.lots[cible]
			mot(`lot_{string.sub(code, 1, 1)}_{cible}`, lot.fr, lot.en)
		elseif genre == "livraison" or genre == "exploration" then
			-- Les noms de lieux restent les mêmes dans les deux langues.
			for _, nom in cible do
				mot("lieu_ct_" .. nom, noms[nom], noms[nom])
			end
		end
	end
end

return { fr = fr, en = en }
