--!strict
-- Présence d'un personnage d'histoire POUR UN JOUEUR (logique pure, aucune API Roblox, aucun nom du récit).
-- Profil (où en est ce joueur, ses choix) + règles → présent, absent, ou ailleurs. Les règles sont un secret
-- d'auteur : elles vivent côté serveur (server/histoire/Presences), jamais ici.

export type Profil = {
	-- Quête en cours (« cNN_XX »). Nil : tout est fini.
	quete: string?,
	objectif: number?,
	drapeaux: { [string]: string }?,
}

-- Une place dans le récit : « c7_09 » (début de la quête) ou « c7_09/3 » (son troisième objectif).
export type Place = string

export type Regle = {
	-- À partir de cette place (comprise).
	de: Place?,
	-- Jusqu'à cette place (exclue).
	avant: Place?,
	-- Choix exigés.
	si: { [string]: string }?,
	etat: string, -- "present" | "absent" | "ailleurs"
	-- Point du monde où il se trouve (« ailleurs »). Ne part jamais au client.
	lieu: string?,
	-- Service qu'il rendait et qui doit rester quand il n'est pas là.
	service: string?,
}

local PresenceRecit = {}

local PRESENT: Regle = { etat = "present" }

-- Vrai si le joueur a atteint la place. Les identifiants de quête se classent dans l'ordre du récit.
function PresenceRecit.lire(place: Place): (string, number)
	local quete, objectif = string.match(place, "^([%w_]+)/(%d+)$")
	if quete == nil then
		return place, 1
	end
	return quete, tonumber(objectif) or 1
end

local function atteint(profil: Profil, place: Place): boolean
	local quete = profil.quete
	if quete == nil then
		return true
	end
	local cible, numero = PresenceRecit.lire(place)
	if quete ~= cible then
		return quete > cible
	end
	return (profil.objectif or 1) >= numero
end

local function convient(profil: Profil, regle: Regle): boolean
	if regle.de ~= nil and not atteint(profil, regle.de) then
		return false
	end
	if regle.avant ~= nil and atteint(profil, regle.avant) then
		return false
	end
	local exiges: { [string]: string } = regle.si or {}
	local faits: { [string]: string } = profil.drapeaux or {}
	for drapeau, valeur in exiges do
		if faits[drapeau] ~= valeur then
			return false
		end
	end
	return true
end

-- Première règle qui convient ; aucune : le personnage est à son poste.
function PresenceRecit.etat(regles: { [string]: { Regle } }, npcId: string, profil: Profil): Regle
	local liste: { Regle } = regles[npcId] or {}
	for _, regle in liste do
		if convient(profil, regle) then
			return regle
		end
	end
	return PRESENT
end

-- Seule chose que le client apprend : « ici », « cache » ou « forge » (la forge sans le forgeron).
function PresenceRecit.affichage(regle: Regle): string
	if regle.etat == "present" then
		return "ici"
	end
	return if regle.service == "forge" then "forge" else "cache"
end

return PresenceRecit
