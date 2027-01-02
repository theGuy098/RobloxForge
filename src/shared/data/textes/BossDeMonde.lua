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

-- Sous l'annonce : la région et la ville la plus proche.
textes.fr.boss_monde_ou = "%s, près de %s"
textes.en.boss_monde_ou = "%s, near %s"

-- Sur téléphone, la bande ne tient que deux lignes courtes.
textes.fr.boss_monde_bref = "%s · %d min"
textes.en.boss_monde_bref = "%s · %d min"
textes.fr.boss_monde_bientot = "%s : dans %d min"
textes.en.boss_monde_bientot = "%s in %d min"
textes.fr.boss_monde_pres = "Près de %s"
textes.en.boss_monde_pres = "Near %s"

return textes
