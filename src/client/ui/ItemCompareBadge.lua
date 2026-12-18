--!strict
-- Pastille « +x / −x » pour une ligne de comparaison d'équipement (texte et ton produits par
-- ItemCompare.format). Le signe est déjà dans le texte, donc l'information ne dépend pas de la couleur ;
-- le liseré seul porte le ton. Fond cuir et texte crème (contraste 7,02 : 1, voir docs/bible_ui.md) :
-- les couleurs de réussite et d'échec ne servent jamais de fond à du texte, car elles sont trop claires
-- ou trop peu contrastées sur le papier.
-- Composant prévu pour l'infobulle d'équipement (ItemDetail) ; ce fichier ne le branche à rien.

local Theme = require(script.Parent.Theme)

local ItemCompareBadge = {}

-- Couleur du liseré selon le ton logique. Un ton inconnu retombe sur le neutre.
local STROKE_BY_TONE: { [string]: Color3 } = {
	positif = Theme.colors.good,
	negatif = Theme.colors.bad,
	neutre = Theme.colors.muted,
}

function ItemCompareBadge.strokeColor(tone: string): Color3
	return STROKE_BY_TONE[tone] or Theme.colors.muted
end

-- Crée la pastille dans `parent` et la renvoie. `formatted` est la sortie de ItemCompare.format :
-- { text, tone }. La largeur suit le texte ; la hauteur aussi, avec 15 px au minimum (Theme.label).
function ItemCompareBadge.build(
	parent: Instance,
	formatted: { text: string, tone: string },
	order: number?
): TextLabel
	local badge = Theme.label(parent, formatted.text, 15, Theme.colors.cream)
	badge.BackgroundTransparency = 0
	badge.BackgroundColor3 = Theme.colors.accent
	badge.TextXAlignment = Enum.TextXAlignment.Center
	-- Une pastille ne coupe pas son texte : elle s'élargit avec lui.
	badge.TextWrapped = false
	badge.AutomaticSize = Enum.AutomaticSize.XY
	badge.Size = UDim2.fromOffset(0, 0)
	badge.LayoutOrder = order or 0
	Theme.corner(badge, 6)
	Theme.stroke(badge, ItemCompareBadge.strokeColor(formatted.tone), 2)
	Theme.padding(badge, 4)
	return badge
end

return ItemCompareBadge
