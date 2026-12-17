--!strict
-- Choix de l'astuce affichée à l'écran de chargement. Logique pure : le hasard est une graine
-- passée en paramètre, et la liste peut être injectée (sinon on prend shared/data/LoadingTips).
-- Garanties : jamais la même astuce deux fois de suite, et jamais une astuce « PC » sur mobile
-- (ni l'inverse) sauf si aucune autre n'existe.

export type Tip = { text: string, platform: string }

local TipData: { Tip } = (require :: any)(
	if game ~= nil then script.Parent.Parent.data.LoadingTips else "../data/LoadingTips"
)

local LoadingTips = {}

-- Indices des astuces adaptées à l'appareil, sans l'indice interdit (la dernière affichée).
local function candidatesFor(tips: { Tip }, isTouch: boolean, lastIndex: number?): { number }
	local result = {}
	for index, tip in tips do
		local fits = tip.platform == "all"
			or (isTouch and tip.platform == "touch")
			or (not isTouch and tip.platform == "pc")
		if fits and index ~= lastIndex then
			table.insert(result, index)
		end
	end
	return result
end

-- Renvoie (indice, texte) de l'astuce à afficher. `seed` est un entier ou un nombre quelconque :
-- une valeur non finie ou négative est ramenée à une graine valide, sans jamais lever d'erreur.
-- `tips` est facultatif : par défaut, on utilise la table de données partagée.
function LoadingTips.pick(
	seed: number,
	lastIndex: number?,
	isTouch: boolean,
	tips: { Tip }?
): (number, string)
	local list = tips or TipData
	if #list == 0 then
		return 0, ""
	end

	local candidates = candidatesFor(list, isTouch, lastIndex)
	if #candidates == 0 then
		-- Une seule astuce disponible au total : la répétition est alors inévitable.
		candidates = candidatesFor(list, isTouch, nil)
	end

	local safeSeed = 0
	if seed == seed and seed ~= math.huge and seed ~= -math.huge then
		safeSeed = math.floor(math.abs(seed))
	end
	local index = candidates[(safeSeed % #candidates) + 1]
	return index, list[index].text
end

return LoadingTips
