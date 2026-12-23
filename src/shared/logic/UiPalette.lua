--!strict
-- Palette de l'interface (plan directeur §20.2), en RVB 0-255, sous des noms d'usage. Seul endroit où ces
-- couleurs sont écrites : Theme.lua en fait des Color3, tests/UiPalette.spec.lua vérifie les contrastes et
-- qu'aucune page n'écrit une couleur en direct.
--
-- Deux ors, à ne pas mélanger :
--   * `filet` (or mat) : filets, tranches, bordures. Du décor, jamais du texte.
--   * `goldAlive` (or vivant) : « le sceau est passé par ici ». Réservé à la fêlure, aux marques, à la voix,
--     aux secrets et aux objets légendaires.

export type Rgb = { number }

local UiPalette = {}

-- Contraste minimal d'un texte (WCAG AA) et d'un élément d'interface qui n'est pas du texte.
UiPalette.TEXT_CONTRAST = 4.5

-- Fonds.
UiPalette.paper = { 244, 237, 222 } -- page du livre d'ivoire
UiPalette.paperShade = { 235, 226, 207 } -- en-têtes, cartes, lignes de liste
UiPalette.paperLight = { 251, 247, 238 } -- champs de saisie, carte choisie
UiPalette.night = { 28, 23, 19 } -- voile, bandeaux posés sur la scène

-- Textes et états sur ivoire.
UiPalette.day = {
	text = { 43, 33, 24 },
	soft = { 104, 88, 70 },
	good = { 62, 104, 58 },
	bad = { 158, 52, 42 },
	warn = { 150, 78, 30 },
}
-- Textes sur nuit.
UiPalette.dark = {
	text = { 251, 247, 238 },
	soft = { 190, 186, 178 },
	good = { 158, 200, 146 },
	bad = { 238, 142, 122 },
}

UiPalette.rarityDay = {
	commun = { 98, 98, 98 },
	rare = { 38, 92, 168 },
	epique = { 122, 60, 172 },
	-- Encre : le légendaire s'écrit à l'encre sur un fond d'or vivant.
	legendaire = { 43, 33, 24 },
} :: { [string]: Rgb }
UiPalette.rarityNight = {
	commun = { 190, 186, 178 },
	rare = { 122, 176, 240 },
	epique = { 198, 150, 240 },
	legendaire = { 240, 190, 72 },
} :: { [string]: Rgb }

UiPalette.filet = { 201, 162, 75 }
UiPalette.goldAlive = { 240, 190, 72 }

-- Jauges de l'écran de jeu : du texte crème passe dessus, elles doivent donc rester assez sombres.
UiPalette.life = { 178, 60, 48 }
UiPalette.energy = { 52, 104, 160 }

local function channel(value: number): number
	local v = value / 255
	return if v <= 0.03928 then v / 12.92 else ((v + 0.055) / 1.055) ^ 2.4
end

-- Luminance relative WCAG.
function UiPalette.luminance(rgb: Rgb): number
	return 0.2126 * channel(rgb[1]) + 0.7152 * channel(rgb[2]) + 0.0722 * channel(rgb[3])
end

-- Rapport de contraste WCAG (1 à 21).
function UiPalette.contrast(a: Rgb, b: Rgb): number
	local la, lb = UiPalette.luminance(a), UiPalette.luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

-- Couleur de texte la plus lisible sur un fond : l'encre ou la crème.
function UiPalette.textOn(background: Rgb): Rgb
	local ink, cream = UiPalette.day.text, UiPalette.dark.text
	return if UiPalette.contrast(ink, background) >= UiPalette.contrast(cream, background)
		then ink
		else cream
end

return UiPalette
