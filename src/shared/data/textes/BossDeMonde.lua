--!strict
-- Noms des attaques, annonces de phase et noms des boss de monde (écrits dans data/BossDeMondeData).

local Data = require("../BossDeMondeData")

type Table = { [string]: string }

local textes: { fr: Table, en: Table } = { fr = {}, en = {} }
for _, def in Data.fiches do
	local fiche = def.textes :: { fr: Table, en: Table }
	for cle, texte in fiche.fr do
		textes.fr[cle] = texte
	end
	for cle, texte in fiche.en do
		textes.en[cle] = texte
	end
end

return textes
