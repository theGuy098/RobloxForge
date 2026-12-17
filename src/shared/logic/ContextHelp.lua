--!strict
-- Aides contextuelles (suggestion 24) : un court conseil en français, affiché une seule fois par
-- système de jeu. Le texte dépend du mode de saisie : « Touchez… » sur tactile, « Cliquez… » ou
-- « Appuyez sur [touche]… » sur PC. Module pur : l'état « déjà vu » est passé et renvoyé, jamais
-- modifié sur place.

local ContextHelp = {}

export type Entry = { touch: string, pc: string }

-- Longueur maximale d'une aide, en caractères : une aide plus longue ne tient pas dans une bulle.
ContextHelp.MAX_LENGTH = 90

-- Registre des aides, par identifiant de déclencheur. Les touches citées sont celles du jeu.
local ENTRIES: { [string]: Entry } = {
	forge = {
		touch = "Touchez l'enclume pour forger une arme ou une armure.",
		pc = "Appuyez sur E près de l'enclume pour forger.",
	},
	market = {
		touch = "Touchez le stand du marché pour acheter ou vendre.",
		pc = "Appuyez sur E devant le stand pour commercer.",
	},
	destiny = {
		touch = "Touchez Destin dans le menu pour répartir vos points.",
		pc = "Appuyez sur N pour ouvrir Destin et répartir vos points.",
	},
	chests = {
		touch = "Touchez le coffre pour l'ouvrir et voir son contenu.",
		pc = "Appuyez sur E devant le coffre pour l'ouvrir.",
	},
	inventory = {
		touch = "Touchez le menu puis Inventaire pour voir vos objets.",
		pc = "Appuyez sur I pour ouvrir votre inventaire.",
	},
	harvest = {
		touch = "Touchez la ressource pour la récolter.",
		pc = "Appuyez sur E devant la ressource pour la récolter.",
	},
	map = {
		touch = "Touchez le bouton de la carte pour la voir en grand.",
		pc = "Cliquez sur le bouton de la carte pour la voir en grand.",
	},
	skills = {
		touch = "Touchez une compétence pour l'utiliser, elle se recharge ensuite.",
		pc = "Appuyez sur 1 à 4 ou R, F, G pour lancer une compétence.",
	},
}

-- Liste triée des déclencheurs connus.
function ContextHelp.ids(): { string }
	local list = {}
	for id in ENTRIES do
		table.insert(list, id)
	end
	table.sort(list)
	return list
end

-- Texte d'aide d'un déclencheur, ou nil s'il est inconnu.
function ContextHelp.text(triggerId: string, isTouch: boolean): string?
	local entry = ENTRIES[triggerId]
	if entry == nil then
		return nil
	end
	return if isTouch then entry.touch else entry.pc
end

-- Renvoie l'aide à afficher pour ce déclencheur, si elle n'a pas encore été vue, et le nouvel état
-- « déjà vu ». L'état reçu n'est jamais modifié : on travaille sur une copie.
function ContextHelp.next(
	seen: { [string]: boolean },
	triggerId: string,
	isTouch: boolean
): (string?, { [string]: boolean })
	local updated: { [string]: boolean } = {}
	if type(seen) == "table" then
		for id, value in seen do
			updated[id] = value
		end
	end
	local text = ContextHelp.text(triggerId, isTouch)
	if text == nil or updated[triggerId] == true then
		return nil, updated
	end
	updated[triggerId] = true
	return text, updated
end

return ContextHelp
