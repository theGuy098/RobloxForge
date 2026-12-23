--!strict
-- Couleur des arbres par le code : palette d'un biome, mélange doux entre deux biomes voisins, petite variation
-- par arbre à graine fixe, application à un modèle. Seule `appliquer` touche à l'API Roblox, le reste est pur.
-- Pièces reconnues : Tronc (ou Tige), Tronc_clair (bouleau), Feuilles_ombre, Feuilles_milieu, Feuilles_lumiere,
-- Fleurs, Fruits.

local Donnees = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.PalettesArbres else "../data/PalettesArbres"
)

export type RGB = { number }
export type Palette = {
	Tronc: RGB,
	Feuilles_ombre: RGB,
	Feuilles_milieu: RGB,
	Feuilles_lumiere: RGB,
	Fleurs: RGB,
}

local ROLES = { "Tronc", "Feuilles_ombre", "Feuilles_milieu", "Feuilles_lumiere", "Fleurs" }
local FEUILLES = { Feuilles_ombre = true, Feuilles_milieu = true, Feuilles_lumiere = true }
-- Un rameau de buisson ou de conifère se colore comme un tronc.
local ALIAS: { [string]: string } = { Tige = "Tronc", Branches = "Tronc" }

-- Écorce blanche du bouleau : elle ne prend qu'une part de la teinte du tronc du biome.
local ECORCE_CLAIRE: RGB = { 238, 232, 222 }
local PART_CLAIRE = 0.75
local FRUITS: RGB = { 214, 48, 36 } -- une pomme reste rouge dans tous les biomes

-- Nombre de nuances par biome. Des couleurs en nombre limité laissent le moteur regrouper les arbres semblables.
local NUANCES = 6
local ECART_TEINTE = 0.10 -- part du chemin vers la couleur voisine (plus jaune ou plus froide) à la nuance extrême
local ECART_CLARTE = 0.07 -- écart de clarté à la nuance extrême
local PAS_MELANGE = 4 -- le passage d'un biome à l'autre se fait en quarts

local ColorationArbres = {}
ColorationArbres.ROLES = ROLES
ColorationArbres.NUANCES = NUANCES

local function borne(v: number): number
	return math.clamp(math.floor(v + 0.5), 0, 255)
end

local function mixer(a: RGB, b: RGB, t: number): RGB
	return {
		borne(a[1] + (b[1] - a[1]) * t),
		borne(a[2] + (b[2] - a[2]) * t),
		borne(a[3] + (b[3] - a[3]) * t),
	}
end

local function eclaircir(c: RGB, facteur: number): RGB
	return { borne(c[1] * facteur), borne(c[2] * facteur), borne(c[3] * facteur) }
end

-- Palette d'un biome ou d'une saison ; « zone_rives » vaut « rives ». Rend nil si l'identifiant est inconnu.
function ColorationArbres.palette(id: string): Palette?
	local palettes = Donnees.palettes :: { [string]: Palette }
	return palettes[id] or palettes[(string.gsub(id, "^zone_", ""))]
end

-- Mélange de deux palettes, t de 0 (a) à 1 (b), borné.
function ColorationArbres.melanger(a: Palette, b: Palette, t: number): Palette
	local k = math.clamp(t, 0, 1)
	local out: any = {}
	for _, role in ROLES do
		out[role] = mixer((a :: any)[role], (b :: any)[role], k)
	end
	return out :: Palette
end

-- Graine stable d'un arbre d'après sa place au sol (studs) : le même arbre garde sa couleur d'une partie à l'autre.
function ColorationArbres.graine(x: number, z: number): number
	local a, b = math.floor(x + 0.5), math.floor(z + 0.5)
	return (a * 73856 + b * 19349 + a * b * 31) % 1000003
end

-- Nuance d'un arbre : les trois tons de feuilles bougent ensemble, pour garder le dégradé du dessous au dessus.
function ColorationArbres.varier(palette: Palette, graine: number): Palette
	local n = math.floor(math.abs(graine)) % NUANCES
	local s = n / (NUANCES - 1) * 2 - 1 -- de -1 (plus froid, plus sombre) à 1 (plus chaud, plus clair)
	-- La clarté suit un autre ordre que la teinte, sinon les six nuances formeraient une simple rampe.
	local clarte = 1 + ECART_CLARTE * (((n * 5 + 2) % NUANCES) / (NUANCES - 1) * 2 - 1)
	local tons = palette :: any
	local out: any = {}
	for _, role in ROLES do
		out[role] = table.clone(tons[role])
	end
	local pas = math.abs(s) * ECART_TEINTE
	if s >= 0 then
		out.Feuilles_ombre = mixer(tons.Feuilles_ombre, tons.Feuilles_milieu, pas)
		out.Feuilles_milieu = mixer(tons.Feuilles_milieu, tons.Feuilles_lumiere, pas)
	else
		out.Feuilles_milieu = mixer(tons.Feuilles_milieu, tons.Feuilles_ombre, pas)
		out.Feuilles_lumiere = mixer(tons.Feuilles_lumiere, tons.Feuilles_milieu, pas)
	end
	for role in FEUILLES do
		out[role] = eclaircir(out[role], clarte)
	end
	out.Tronc = eclaircir(tons.Tronc, 2 - clarte)
	return out :: Palette
end

-- Palette complète d'un arbre. `voisin` et `t` (0 à 1) servent près d'une frontière entre deux biomes.
function ColorationArbres.pour(biome: string, graine: number, voisin: string?, t: number?): Palette?
	local base = ColorationArbres.palette(biome)
	if base == nil then
		return nil
	end
	local autre = if voisin ~= nil then ColorationArbres.palette(voisin) else nil
	if autre ~= nil and t ~= nil then
		base =
			ColorationArbres.melanger(base, autre, math.floor(t * PAS_MELANGE + 0.5) / PAS_MELANGE)
	end
	return ColorationArbres.varier(base :: Palette, graine)
end

-- Couleur d'une pièce d'après son nom, ou nil si elle ne se colore pas.
function ColorationArbres.couleur(palette: Palette, nom: string): RGB?
	if nom == "Tronc_clair" then
		return mixer(palette.Tronc, ECORCE_CLAIRE, PART_CLAIRE)
	elseif nom == "Fruits" then
		return FRUITS
	end
	return (palette :: any)[ALIAS[nom] or nom]
end

-- Colore un modèle. Une feuille texturée se teinte par SurfaceAppearance.Color, une pièce peinte par Color.
function ColorationArbres.appliquer(modele: Instance, palette: Palette)
	for _, piece in modele:GetDescendants() do
		if not piece:IsA("MeshPart") then
			continue
		end
		local c = ColorationArbres.couleur(palette, piece.Name)
		if c == nil then
			continue
		end
		local couleur = Color3.fromRGB(c[1], c[2], c[3])
		piece.Color = couleur
		local surface = piece:FindFirstChildOfClass("SurfaceAppearance")
		if surface ~= nil then
			surface.Color = couleur
		end
	end
end

return ColorationArbres
