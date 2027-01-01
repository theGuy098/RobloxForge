--!strict
-- Boss qui n'avaient pas de combat : une fiche par boss, au format joué par shared/logic/DungeonBoss.
-- Tout est derrière le drapeau `bossPhasesNouveaux` : éteint, `pour` ne rend rien et rien ne change.

local liste: { any } = {
	require("./GolemLivreRose"),
	require("./ChauveSourisGeode"),
	require("./GolemDuoNoirBlanc"),
	require("./TrexRougeFlamme"),
	require("./MageHorloge"),
	require("./DjinnSoleilNoir"),
	require("./DragonSakuraBlanc"),
	require("./DragonLuneOrange"),
	require("./OniTambours"),
	require("./BaleineNavireSquelette"),
	require("./BaleineNavireEtoile"),
	require("./GardienDeLaForge"),
}

local parId: { [string]: any } = {}
for _, def in liste do
	parId[def.id] = def
end

local Catalogue = { liste = liste, parId = parId }

-- Fiche du boss `id`, ou nil : drapeau éteint ou boss sans fiche ici.
function Catalogue.pour(id: string, features: { [string]: any }?): any
	if features == nil or features.bossPhasesNouveaux ~= true then
		return nil
	end
	return parId[id]
end

return Catalogue
