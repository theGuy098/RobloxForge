--!strict
-- LE point d'entrée des noms de données en anglais (armes, armures, matières, plats, monstres, gens...).
-- Les données gardent leur nom français : `Noms.dire(nomFrancais)` le traduit au moment de l'afficher.
-- Ce module reste léger (il part avec tous les profils) ; les tables sont dans noms/NomsTables.lua.
-- Drapeau `nomsAnglais` éteint, langue française, tables absentes ou nom inconnu : le texte reçu est rendu tel quel.

local ServerConfig = require("../ServerConfig")
local Strings = require("../Strings")

local Noms = {}

local traducteur: ((string) -> string?)? = nil

function Noms.brancher(en: (string) -> string?)
	traducteur = en
end

function Noms.dire(francais: string): string
	local en = traducteur
	if
		en == nil
		or (ServerConfig.features :: any).nomsAnglais ~= true
		or Strings.getLanguage() ~= "en"
	then
		return francais
	end
	return en(francais) or francais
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
