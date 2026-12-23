--!strict
-- Signes de rareté qui ne reposent pas sur la couleur seule : rang (1 à 4) et couleur de la palette daltonienne.
-- Logique pure : l'interface choisit comment dessiner le rang (segments de bande, losanges), ici on ne fait que
-- le compter et choisir la teinte de remplacement selon le mode d'accessibilité.

local Accessibility = require("./Accessibility")

local RarityMark = {}

export type Rgb = { number }

-- Rang par rareté : plus la rareté est haute, plus le signe a de segments.
local RANKS: { [string]: number } = {
	commun = 1,
	rare = 2,
	epique = 3,
	legendaire = 4,
}

RarityMark.maxRank = 4

-- Rang d'une rareté (1 pour commun ou inconnue : une rareté inconnue ne doit jamais faire planter l'affichage).
function RarityMark.rank(rarity: any): number
	if type(rarity) ~= "string" then
		return 1
	end
	return RANKS[rarity] or 1
end

-- Forme du cadre : nombre de filets, épaisseur du premier (px), losanges aux coins et au milieu des côtés.
-- Deux raretés n'ont jamais la même forme : elles se reconnaissent sans la couleur.
export type Shape = { lines: number, thickness: number, corners: boolean, middles: boolean }

local SHAPES: { [string]: Shape } = {
	commun = { lines = 1, thickness = 1, corners = false, middles = false },
	rare = { lines = 2, thickness = 2, corners = false, middles = false },
	epique = { lines = 2, thickness = 2, corners = true, middles = false },
	legendaire = { lines = 2, thickness = 3, corners = true, middles = true },
}

function RarityMark.shape(rarity: any): Shape
	return SHAPES[rarity] or SHAPES.commun
end

-- Teinte de la palette daltonienne pour `rarity`, ou nil quand le mode est « none » (ou inconnu) : l'appelant garde
-- alors ses couleurs d'origine.
function RarityMark.paletteColor(mode: any, rarity: any): Rgb?
	if not Accessibility.isMode(mode) or mode == "none" or type(rarity) ~= "string" then
		return nil
	end
	return Accessibility.palette(mode).rarity[rarity]
end

return RarityMark
