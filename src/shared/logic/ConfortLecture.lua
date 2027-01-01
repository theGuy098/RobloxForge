--!strict
-- Confort de lecture, partie pure : quelles couleurs remplacer pour un mode daltonien et quelle taille donner à un
-- texte. Les couleurs viennent d'AccessibilityData.palettes, retouchées en clarté pour rester lisibles (4,5 : 1) :
-- `day` se pose sur l'ivoire, `night` sur le fond sombre. Aucun appel Roblox.

local ConfortLecture = {}

export type Rgb = { number }
export type Colors = { rarity: { [string]: Rgb }, status: { [string]: Rgb } }

-- Taille minimale d'un texte réduit (un texte déjà plus petit n'est pas touché).
ConfortLecture.MIN_TEXT = 12
-- Au-delà, un texte est un grand titre, déjà lisible : on ne l'agrandit pas plus.
ConfortLecture.MAX_TEXT = 40

ConfortLecture.colors = {
	protanopia = {
		day = {
			rarity = {
				commun = { 109, 98, 71 },
				rare = { 50, 103, 142 },
				epique = { 69, 59, 186 },
				legendaire = { 155, 78, 0 },
			},
			status = { good = { 51, 108, 105 }, bad = { 158, 60, 46 }, warn = { 140, 87, 0 } },
		},
		night = {
			rarity = { rare = { 137, 147, 104 }, epique = { 148, 121, 255 } },
			status = { good = { 126, 180, 113 }, bad = { 220, 109, 105 }, warn = { 199, 138, 46 } },
		},
	},
	deuteranopia = {
		day = {
			rarity = {
				commun = { 108, 98, 75 },
				rare = { 0, 79, 218 },
				epique = { 134, 74, 158 },
				legendaire = { 149, 82, 0 },
			},
			status = { good = { 10, 78, 171 }, bad = { 162, 32, 53 }, warn = { 64, 107, 92 } },
		},
		night = {
			rarity = { rare = { 134, 126, 255 }, epique = { 183, 117, 205 } },
			status = { good = { 106, 137, 239 }, bad = { 233, 98, 109 }, warn = { 255, 249, 0 } },
		},
	},
	tritanopia = {
		day = {
			rarity = {
				commun = { 98, 101, 77 },
				rare = { 0, 101, 174 },
				epique = { 146, 61, 166 },
				legendaire = { 155, 78, 0 },
			},
			status = { good = { 0, 114, 63 }, bad = { 201, 0, 0 }, warn = { 130, 92, 19 } },
		},
		night = {
			rarity = { rare = { 69, 146, 223 }, epique = { 196, 107, 215 } },
			status = { good = { 72, 191, 134 }, bad = { 255, 81, 31 }, warn = { 185, 140, 67 } },
		},
	},
} :: { [string]: { day: Colors, night: Colors } }

-- Dégâts : le coup reçu et le soin prennent la couleur « mauvais » et « bon » du fond sombre ; le coup donné
-- (blanc) et le critique (or, avec « ! ») ne changent pas.
function ConfortLecture.damageColor(mode: any, kind: string): Rgb?
	local entry = ConfortLecture.colors[mode]
	if entry == nil then
		return nil
	end
	if kind == "taken" then
		return entry.night.status.bad
	elseif kind == "heal" then
		return entry.night.status.good
	end
	return nil
end

-- Signe écrit devant le chiffre, pour que la couleur ne soit pas seule à parler. Rien sans mode daltonien.
function ConfortLecture.damagePrefix(mode: any, kind: string): string
	if ConfortLecture.colors[mode] == nil then
		return ""
	end
	if kind == "taken" then
		return "-"
	elseif kind == "heal" then
		return "+"
	end
	return ""
end

-- Taille à donner à un texte de taille `base` ; `scale` à 1 rend `base` tel quel.
function ConfortLecture.textSize(base: number, scale: number): number
	if scale == 1 then
		return base
	end
	local size = math.floor(base * scale + 0.5)
	if scale < 1 then
		return math.max(size, math.min(base, ConfortLecture.MIN_TEXT))
	end
	return math.min(size, math.max(base, ConfortLecture.MAX_TEXT))
end

return ConfortLecture
