--!strict
-- Noms des attaques et annonces de phase des boss de data/boss (les textes sont écrits dans chaque fiche).

local Catalogue = require("../boss/Catalogue")

type Table = { [string]: string }

local textes: { fr: Table, en: Table } = { fr = {}, en = {} }
for _, def in Catalogue.liste do
	local fiche = def.textes :: { fr: Table, en: Table }
	for cle, texte in fiche.fr do
		textes.fr[cle] = texte
	end
	for cle, texte in fiche.en do
		textes.en[cle] = texte
	end
end

return textes
