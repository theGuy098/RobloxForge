--!strict
-- Textes de la carte dans la langue du joueur (data/textes/Carte).

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local Carte = require(Shared.data.textes.Carte)
local Strings = require(Shared.data.Strings)

local CarteTexte = {}

local function anglais(): boolean
	return Strings.getLanguage() == "en"
end

function CarteTexte.get(cle: string): string
	local textes: { [string]: string } = if anglais() then Carte.en else Carte.fr
	return textes[cle] or cle
end

-- Nom d'un lieu de data/carte (champs `fr` et `en`).
function CarteTexte.nom(lieu: { fr: string, en: string }): string
	return if anglais() then lieu.en else lieu.fr
end

return CarteTexte
