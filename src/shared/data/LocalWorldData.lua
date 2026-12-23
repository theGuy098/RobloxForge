--!strict
-- Monde construit dans la place (3072 x 3072 studs, scripts tools/monde_gen), à ne pas confondre avec
-- ContinentData, qui décrit le grand continent généré (132 km), absent de la place actuelle.
-- Mêmes champs que ContinentData.cities. `x`, `z` : point d'arrivée dégagé, relevé au sol dans Studio.

export type Place = { id: string, x: number, z: number, y: number, radius: number, kind: string }

local cities: { Place } = {
	{ id = "anse_aux_mouettes", x = 0, z = 250, y = 13.8, radius = 130, kind = "ville" },
	{ id = "port_de_mareval", x = -620, z = 650, y = 7, radius = 150, kind = "ville" },
	{ id = "brechemoulin", x = 434, z = -720, y = 36, radius = 145, kind = "ville" },
}

return {
	-- Côté du carré jouable, en studs, centré sur l'origine.
	span = 3072,
	cities = cities,
}
