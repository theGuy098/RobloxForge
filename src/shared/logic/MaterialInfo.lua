--!strict
-- Textes de la fiche d'un matériau (logique pure) : éléments, stats, usages et provenance en français.

local MaterialInfo = {}

MaterialInfo.STATS = {
	{ "durete", "Dureté" },
	{ "tranchant", "Tranchant" },
	{ "souplesse", "Souplesse" },
	{ "conduction", "Conduction" },
	{ "vitalite", "Vitalité" },
}

MaterialInfo.ELEMENTS = {
	feu = "Feu",
	givre = "Givre",
	foudre = "Foudre",
	terre = "Terre",
	eau = "Eau",
	vent = "Vent",
	lumiere = "Lumière",
	ombre = "Ombre",
	nature = "Nature",
	arcane = "Arcane",
	sang = "Sang",
	poison = "Poison",
} :: { [string]: string }

MaterialInfo.USAGES = {
	forge = "Forge",
	couture = "Couture",
	tannerie = "Tannerie",
	alchimie = "Alchimie",
	cuisine = "Cuisine",
	enchantement = "Enchantement",
	decoration = "Décoration",
	commerce = "Commerce",
} :: { [string]: string }

local PLAIN = {
	mine = "Filons (à la pioche)",
	coupe = "Arbres abattus",
	cueillette = "Cueillette",
	champ = "Champs cultivés",
	essence = "Monstres vaincus (rarement)",
	coffre = "Coffres",
	boutique = "Comptoir des marchands",
	atelier = "Fabrication à l'atelier",
} :: { [string]: string }

local SILHOUETTES = {
	slime = "gélatineux",
	carapace = "à carapace",
	golem = "golems",
	humanoide = "humanoïdes",
	serpent = "serpents",
	spectre = "spectraux",
	volant = "volants",
	bete = "bêtes",
} :: { [string]: string }

-- Une ligne par code de provenance (voir MaterialStats). `nameOf` donne le nom d'une espèce.
function MaterialInfo.source(code: string, nameOf: (string) -> string): string
	local kind, target = string.match(code, "^(%a+):(.+)$")
	if kind == "creature" then
		return "Butin : " .. nameOf(target :: string)
	elseif kind == "boss" then
		return "Butin de boss : " .. nameOf(target :: string)
	elseif kind == "chasse" then
		return "Chasse : " .. (target :: string)
	elseif kind == "silhouette" then
		return "Monstres " .. (SILHOUETTES[target :: string] or (target :: string))
	end
	if code == "felure" then
		return "Ouverture de la Fêlure"
	end
	return PLAIN[code] or code
end

return MaterialInfo
