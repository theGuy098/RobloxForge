--!strict
-- Textes ajoutés par les chantiers récents. Chaque chantier écrit les siens dans son propre module
-- `data/textes/<Chantier>.lua` (`return { fr = { cle = "..." }, en = { cle = "..." } }`), listé ci-dessous :
-- ainsi plusieurs chantiers ajoutent des textes sans modifier le même fichier.
-- tests/StringsExtra.spec.lua vérifie que chaque clé existe dans les deux langues, au même format.

type TextTable = { [string]: string }
type Pack = { fr: TextTable, en: TextTable }

local packs: { [string]: Pack } = {
	Commun = require("./textes/Commun"),
	Atelier = require("./textes/Atelier"),
	Monde = require("./textes/Monde"),
	Interfaces = require("./textes/Interfaces"),
	Crime = require("./textes/Crime"),
	Histoire = require("./textes/Histoire"),
}

local fr: TextTable = {}
local en: TextTable = {}
for _, pack in packs do
	for key, text in pack.fr do
		fr[key] = text
	end
	for key, text in pack.en do
		en[key] = text
	end
end

return { packs = packs, fr = fr, en = en }
