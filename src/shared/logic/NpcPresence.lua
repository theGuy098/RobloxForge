--!strict
-- Présence des habitants du monde local dans la rue selon l'heure du jeu (logique pure, aucune API Roblox).
-- Le serveur en tire quels habitants créer ; les tests vérifient « moins de monde la nuit, gardes et veilleurs
-- présents ». L'heure vient de Lighting.ClockTime (0 à 24), la même que NpcSchedule.

-- Chargement d'un module voisin, dans Roblox comme dans les tests Lune.
local function load(group: string, name: string): any
	if game ~= nil then
		return (require :: any)((script :: any).Parent.Parent[group][name])
	end
	return (require :: any)("../" .. group .. "/" .. name)
end

local NpcSchedule = load("logic", "NpcSchedule")
local NpcHabitantsLocaux = load("data", "NpcHabitantsLocaux")

local NpcPresence = {}

-- Rôles qui restent dans la rue toute la journée, nuit comprise : les gardes (patrouille, porte) et le veilleur.
local ALWAYS_OUT: { [string]: boolean } = { garde = true }

-- Distance (studs) sous laquelle un habitant n'apparaît ni ne disparaît : sinon un joueur le verrait surgir ou
-- s'évaporer. Au-delà, l'échange se fait hors de sa vue (derrière un coin de rue, à la porte d'une maison).
NpcPresence.swapRadius = 70

-- Clé qui règle l'horaire d'un habitant : les membres d'une même scène partagent la leur, donc partent et reviennent
-- ensemble (deux personnes qui discutent ne s'évaporent pas l'une après l'autre).
function NpcPresence.key(placeId: string, habitantId: string, scene: string?): string
	if scene == nil then
		return habitantId
	end
	return placeId .. ":" .. scene
end

-- Vrai si l'habitant est dans la rue à cette heure. Un rôle inconnu reste dans la rue (valeur sûre : visible).
function NpcPresence.isOut(key: string, schedule: string, clockTime: number): boolean
	if ALWAYS_OUT[schedule] then
		return true
	end
	local entry = NpcSchedule.at(key, schedule, clockTime)
	if entry == nil then
		return true
	end
	return not NpcHabitantsLocaux.indoors[entry.place]
end

-- Le changement de présence peut-il se faire sans être vu ? `distance` : celle du joueur le plus proche (math.huge
-- sans joueur).
function NpcPresence.canSwap(distance: number): boolean
	return distance >= NpcPresence.swapRadius
end

-- Nombre d'habitants d'un lieu dans la rue à une heure donnée (pour les tests et la mesure).
function NpcPresence.countOut(placeId: string, clockTime: number): number
	local count = 0
	for _, habitant in NpcHabitantsLocaux.places[placeId] or {} do
		if
			NpcPresence.isOut(
				NpcPresence.key(placeId, habitant.id, habitant.scene),
				habitant.schedule,
				clockTime
			)
		then
			count += 1
		end
	end
	return count
end

return NpcPresence
