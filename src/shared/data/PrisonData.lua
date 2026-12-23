--!strict
-- La prison de la cathédrale (PD §14.3 et §8.3). Une punition courte, avec de quoi s'occuper.
-- Les cellules portent les noms du plan (art/blender/batiments/cathedrale.py) : 34 en tout. Leur position
-- dans le monde est fournie au service par la session principale (la cathédrale n'est pas encore posée).

local cells: { string } = {}
for n = 1, 12 do
	table.insert(cells, "Cellule O" .. n)
	table.insert(cells, "Cellule E" .. n)
end
local ordinary = #cells
for n = 1, 6 do
	table.insert(cells, "Isolement O" .. n)
end
for n = 1, 4 do
	table.insert(cells, "Isolement E" .. n)
end

export type Activity = { seconds: number, reduces: number }

return {
	cells = cells,
	-- Les premières de la liste sont les cellules ordinaires ; la suite est l'isolement.
	ordinaryCells = ordinary,
	-- Primes à partir de cette part d'heure de gain : isolement.
	isolationHours = 1.5,

	-- Peine en secondes de jeu.
	sentenceMin = 180,
	sentenceMax = 900,
	sentencePerHour = 600, -- secondes par heure de gain de prime
	surrenderFactor = 0.5,
	surrenderMin = 90,

	-- Les activités ne retirent jamais plus que cette part de la peine.
	activityMaxShare = 0.5,
	activities = {
		casser_pierres = { seconds = 20, reduces = 25 },
		coudre_bandages = { seconds = 30, reduces = 40 },
	} :: { [string]: Activity },

	-- Évasion par l'Égout, à plusieurs.
	escape = {
		stages = { "grille", "egout", "porte" },
		minPlayers = 2,
		maxPlayers = 4,
		-- Les deux gestes d'une étape doivent se suivre de près.
		windowSeconds = 10,
		catchChance = 0.2,
		caughtSeconds = 60,
		cooldownSeconds = 180,
		-- Part d'heure de gain ajoutée à la prime d'un évadé.
		bountyHours = 0.25,
	},

	releaseTown = "vigile_sur_neige",
	-- Au-delà de cette distance de sa cellule, le prisonnier y est ramené.
	leashStuds = 700,
}
