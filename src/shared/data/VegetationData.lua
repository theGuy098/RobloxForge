--!strict
-- Réglages des plantes, par espèce : comment elles bougent au vent. Aucune logique ici ; VentController les lit.
-- `periode` : secondes d'un balancement des maîtresses ; `houppier`, `branche` : radians à pleine force ;
-- `feuilles` : studs parcourus par la pointe des rameaux.

export type Souplesse = { periode: number, houppier: number, branche: number, feuilles: number }

local VegetationData = {}

local especes: { [string]: Souplesse } = {
	erable = { periode = 3.4, houppier = 0.022, branche = 0.060, feuilles = 0.16 },
	saule = { periode = 4.6, houppier = 0.024, branche = 0.075, feuilles = 0.75 },
	sapin = { periode = 3.0, houppier = 0.012, branche = 0.030, feuilles = 0.12 },
	noisetier = { periode = 2.2, houppier = 0, branche = 0.10, feuilles = 0.14 },
	aubepine = { periode = 1.9, houppier = 0, branche = 0.07, feuilles = 0.10 },
}
VegetationData.especes = especes
VegetationData.parDefaut = especes.erable

-- Vent selon le palier de qualité (QualityPresets). `portee` : studs au-delà desquels plus aucun os ne bouge ;
-- `cadence` : mises à jour par seconde ; `plantes` : arbres et arbustes animés au plus.
export type Palier = { portee: number, cadence: number, plantes: number }
VegetationData.paliers = {
	tres_bas = { portee = 25, cadence = 15, plantes = 4 },
	bas = { portee = 40, cadence = 20, plantes = 8 },
	moyen = { portee = 90, cadence = 30, plantes = 18 },
	haut = { portee = 150, cadence = 60, plantes = 40 },
} :: { [string]: Palier }

-- Espèce d'un modèle : « erable_01 » donne « erable ».
function VegetationData.espece(modele: string): string
	return (string.gsub(modele, "_%d+$", ""))
end

return VegetationData
