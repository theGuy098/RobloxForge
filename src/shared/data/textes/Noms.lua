--!strict
-- LE point d'entrée des noms de données en anglais (armes, armures, matières, plats, monstres, gens...).
-- Les données gardent leur nom français : `Noms.dire(nomFrancais)` le traduit au moment de l'afficher.
-- Les tables sont rangées par famille (textes/Noms*.lua), clé = le texte français exact.
-- Drapeau `nomsAnglais` éteint, langue française ou nom inconnu : le texte reçu est rendu tel quel.

local ServerConfig = require("../ServerConfig")
local Strings = require("../Strings")
local Matieres = require("./NomsMatieres")
local Armures = require("./NomsArmures")
local Gens = require("./NomsGens")

local FAMILLES: { { [string]: string } } = {
	require("./NomsArmes"),
	require("./NomsMonstres"),
	require("./NomsCombat"),
	require("./NomsDivers"),
	require("./NomsButins"),
	require("./NomsQuetes"),
}

local Noms = {}

-- Traduction pure (sans drapeau ni langue) : nil si le nom n'est pas connu.
function Noms.en(francais: string): string?
	for _, famille in FAMILLES do
		local anglais = famille[francais]
		if anglais then
			return anglais
		end
	end
	local compose = Gens.traduire(francais, Noms.en)
		or Armures.traduire(francais)
		or Matieres.traduire(francais)
	if compose then
		return compose
	end
	-- « <titre d'ultime> : <arme> ».
	local titre, arme = string.match(francais, "^(.-) : (.+)$")
	if titre then
		local a, b = Noms.en(titre :: string), Noms.en(arme :: string)
		return if a and b then `{a}: {b}` else nil
	end
	return nil
end

function Noms.dire(francais: string): string
	if (ServerConfig.features :: any).nomsAnglais ~= true or Strings.getLanguage() ~= "en" then
		return francais
	end
	return Noms.en(francais) or francais
end

-- Texte à balises (étiquette au-dessus d'un habitant) : chaque morceau entre deux balises est traduit.
function Noms.balises(texte: string): string
	return (
		string.gsub(texte, ">([^<>\n]+)<", function(morceau: string)
			return ">" .. Noms.dire(morceau) .. "<"
		end)
	)
end

return Noms
