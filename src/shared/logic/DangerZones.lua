--!strict
-- Évaluation du danger d'une zone de chasse pour un niveau de joueur (logique pure, sans API Roblox).
-- Les niveaux de zone viennent de Bestiary (zones minLevel/maxLevel) : WorldData ne les porte pas.
-- Le verdict se lit par la couleur, le texte ET une icône identifiée, pour rester lisible en daltonisme.

export type Band = "sure" | "adaptee" | "risquee" | "mortelle"

export type Assessment = {
	band: Band,
	-- Couleur RGB (0 à 255) : repère secondaire, jamais le seul.
	color: { number },
	-- Libellé court en français, pour l'écran de zone.
	label: string,
	-- Avertissement court en français ; vide pour les zones sûres et adaptées.
	warning: string,
	-- Identifiant d'icône à résoudre par l'interface : "check", "warn1", "skull".
	icon: string,
	-- Vrai à partir de la bande « risquée » : l'interface affiche alors l'avertissement en évidence.
	warn: boolean,
}

local DangerZones = {}

-- Seuils, en niveaux, par rapport au niveau de la zone :
--   - le joueur est au moins OVERLEVEL_MARGIN niveaux au-dessus du maximum de la zone : zone « sûre » (facile) ;
--   - il est au plus TOLERANCE niveaux sous le minimum : zone « adaptée » ;
--   - il est jusqu'à RISKY_GAP niveaux sous le minimum : zone « risquée » ;
--   - au-delà : zone « mortelle ».
-- Le plafond « sûre » est à 5 niveaux au-dessus du maximum : au-delà, le monstre ne menace plus.
DangerZones.OVERLEVEL_MARGIN = 5
DangerZones.TOLERANCE = 2
DangerZones.RISKY_GAP = 6

local BANDS: { [Band]: { color: { number }, label: string, warning: string, icon: string, warn: boolean } } =
	{
		sure = {
			color = { 92, 168, 214 },
			label = "Zone facile",
			warning = "",
			icon = "check",
			warn = false,
		},
		adaptee = {
			color = { 120, 190, 100 },
			label = "Zone adaptée",
			warning = "",
			icon = "check",
			warn = false,
		},
		risquee = {
			color = { 232, 156, 56 },
			label = "Zone risquée",
			warning = "Les monstres ici sont plus forts que toi. Prends des soins et reste groupé.",
			icon = "warn1",
			warn = true,
		},
		mortelle = {
			color = { 210, 64, 64 },
			label = "Zone mortelle",
			warning = "Trop dangereux pour ton niveau. Tu risques la mort à chaque combat.",
			icon = "skull",
			warn = true,
		},
	}

-- Entier positif : les niveaux sont des entiers ; une valeur absurde est ramenée à 1 plutôt que rejetée.
local function level(value: number): number
	if value ~= value or value == math.huge then
		return 1
	end
	return math.max(1, math.floor(value))
end

-- Bande de danger pour un niveau de joueur. Si le minimum dépasse le maximum, les deux sont échangés.
function DangerZones.bandOf(playerLevel: number, zoneMinLevel: number, zoneMaxLevel: number): Band
	local player = level(playerLevel)
	local low = level(zoneMinLevel)
	local high = level(zoneMaxLevel)
	if low > high then
		low, high = high, low
	end
	if player >= high + DangerZones.OVERLEVEL_MARGIN then
		return "sure"
	end
	local below = low - player
	if below <= DangerZones.TOLERANCE then
		return "adaptee"
	end
	if below <= DangerZones.RISKY_GAP then
		return "risquee"
	end
	return "mortelle"
end

-- Évaluation complète : bande, couleur, textes et icône. Toutes les entrées sont validées par bandOf.
function DangerZones.assess(
	playerLevel: number,
	zoneMinLevel: number,
	zoneMaxLevel: number
): Assessment
	local band: Band = DangerZones.bandOf(playerLevel, zoneMinLevel, zoneMaxLevel)
	local data = BANDS[band]
	return {
		band = band,
		color = { data.color[1], data.color[2], data.color[3] },
		label = data.label,
		warning = data.warning,
		icon = data.icon,
		warn = data.warn,
	}
end

return DangerZones
