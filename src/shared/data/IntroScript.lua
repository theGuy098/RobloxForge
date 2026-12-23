--!strict
-- Accueil de Gélatin (données) : il présente le monde, la façon de progresser et de se spécialiser, puis envoie le
-- joueur vers la première quête principale. Chaque réplique est une clé de Strings et un plan de caméra.
-- `shot` absent : gros plan sur Gélatin. Sinon la caméra vole de `from` à `to` en visant `look` ; les hauteurs sont
-- comptées depuis le sol trouvé sous chaque point (monde local de la place, voir LocalWorldData).

export type Spot = { x: number, z: number, up: number }
export type Shot = { from: Spot, to: Spot, look: Spot }
export type Line = { key: string, shot: Shot? }

local IntroScript = {}

IntroScript.lines = {
	{ key = "intro_line_1" },
	{
		key = "intro_line_2", -- Anse-aux-Mouettes, la guilde
		shot = {
			from = { x = 120, z = 400, up = 75 },
			to = { x = 70, z = 360, up = 55 },
			look = { x = 0, z = 245, up = 4 },
		},
	},
	{
		key = "intro_line_3", -- Port-de-Mareval puis Brèchemoulin
		shot = {
			from = { x = 330, z = -560, up = 85 },
			to = { x = 375, z = -585, up = 65 },
			look = { x = 434, z = -720, up = 10 },
		},
	},
	{
		key = "intro_line_4", -- le premier camp
		shot = {
			from = { x = 180, z = 255, up = 26 },
			to = { x = 195, z = 240, up = 18 },
			look = { x = 230, z = 200, up = 2 },
		},
	},
	{
		key = "intro_line_5", -- les gisements de fer
		shot = {
			from = { x = 314, z = -494, up = 13 },
			to = { x = 321, z = -501, up = 9 },
			look = { x = 340, z = -520, up = 1 },
		},
	},
	{ key = "intro_line_6" },
	{ key = "intro_line_7" },
	{ key = "intro_line_8" },
	{ key = "intro_line_9" },
} :: { Line }

-- Temps de lecture laissé après la dernière lettre, en secondes : une base, puis un peu par caractère.
IntroScript.READ_BASE = 1.4
IntroScript.READ_PER_CHAR = 0.03
-- Vitesse d'écriture (caractères par seconde).
IntroScript.TYPE_SPEED = 45

-- Durée totale si le joueur ne touche à rien, en secondes (sans le titre).
function IntroScript.duration(lengthOf: (key: string) -> number): number
	local total = 0
	for _, line in IntroScript.lines do
		local length = lengthOf(line.key)
		total += length / IntroScript.TYPE_SPEED + IntroScript.READ_BASE + length * IntroScript.READ_PER_CHAR
	end
	return total
end

return IntroScript
