--!strict
-- Construit une ligne de poisson au même format que PecheData, sans en dépendre (pas de boucle de requires).

local Commun = {}

function Commun.fish(
	id: string,
	weight: number,
	strength: number,
	fatigue: number,
	habitats: { [string]: number },
	hours: { { number } }?,
	offHours: number,
	weather: { [string]: number }?,
	legendary: boolean?
): any
	return {
		id = id,
		weight = weight,
		strength = strength,
		fatigue = fatigue,
		habitats = habitats,
		hours = hours,
		offHours = offHours,
		weather = weather or {},
		legendary = legendary,
	}
end

return Commun
