--!strict
-- Textes que le serveur écrit en français (invites) ou compose avec un nom dedans (« Quête acceptée : %s »).
-- Les deux langues viennent de Strings : ici, seulement la liste des clés et la reconnaissance du texte composé.

local Strings = require("../Strings")

local CLES = {
	"quest_accepted",
	"quest_abandoned",
	"quest_reward",
	"quest_ready_notice",
	"quest_objective_kill",
	"quest_objective_harvest",
	"quest_objective_hunt",
	"quest_objective_message",
	"quest_label_hunt",
	"quest_label_kill",
	"quest_label_harvest",
	"quest_label_message",
	"quest_label_back",
	"quest_label_pickup",
	"quest_label_train",
	"travel_arrived",
	"place_discovered",
	"npc_role_habitant",
	"npc_role_donneur",
	"npc_role_marchand",
	"npc_role_passeur",
	"npc_prompt",
	"npc_open_workshop",
	"npc_open_market",
	"npc_open_forge",
	"shop_prompt_action",
	"shop_npc_name",
	"forge_title",
	"craft_station_name",
	"menu_classes",
	"interfaces_coffre_ouvrir",
	"crime_objets_tombes",
	"crime_ramasser",
	"marche_ouvrir",
	"marche_objet",
	"repere_guilde_action",
	"repere_guilde_objet",
}

type Gabarit = { motif: string, anglais: string, fixe: number }

local Gabarits = {}

local exacts: { [string]: string } = {}
local composes: { Gabarit } = {}
local pret = false

-- Lit les deux langues d'un coup (sans rendre la main), puis remet la langue du joueur.
local function preparer()
	pret = true
	local langue = Strings.getLanguage()
	local francais: { [string]: string } = {}
	Strings.setLanguage("fr")
	for _, cle in CLES do
		if Strings.has(cle) then
			francais[cle] = Strings.get(cle)
		end
	end
	Strings.setLanguage("en")
	for cle, texte in francais do
		local anglais = Strings.get(cle)
		if string.find(texte, "%%[sd]") then
			Gabarits.ajouter(texte, anglais)
		else
			exacts[texte] = anglais
		end
	end
	Strings.setLanguage(langue)
end

-- Enregistre « français à trous » -> « anglais à trous » (%s et %d, dans le même ordre).
function Gabarits.ajouter(francais: string, anglais: string)
	local motif = string.gsub(francais, "[%^%$%(%)%.%[%]%*%+%-%?]", "%%%0")
	motif = string.gsub(motif, "%%s", "(.-)")
	motif = string.gsub(motif, "%%d", "(%%d+)")
	local reste = string.gsub(francais, "%%[sd]", "")
	table.insert(composes, { motif = `^{motif}$`, anglais = anglais, fixe = #reste })
	-- Le plus précis d'abord : « %s : %d / %d » est le plus vague.
	table.sort(composes, function(a, b)
		return a.fixe > b.fixe
	end)
end

-- `autre` traduit ce qui remplit un trou (un nom) ; un nom inconnu reste tel quel.
function Gabarits.traduire(francais: string, autre: (string) -> string?): string?
	if not pret then
		preparer()
	end
	local exact = exacts[francais]
	if exact then
		return exact
	end
	for _, gabarit in composes do
		local trous = { string.match(francais, gabarit.motif) }
		if #trous > 0 then
			local rang = 0
			local resultat = string.gsub(gabarit.anglais, "%%[sd]", function()
				rang += 1
				local valeur = tostring(trous[rang] or "")
				return autre(valeur) or valeur
			end)
			return resultat
		end
	end
	return nil
end

return Gabarits
