--!strict
-- Séries numérotées : les `max` premières pièces d'un modèle ont un numéro unique. Document commun à tous les
-- serveurs `{ n = dernier numéro, by = { [pièce] = numéro } }`. Redemander pour la même pièce rend le même numéro.

local Series = {}

Series.MAX = 100

function Series.number(doc: any, piece: string): number?
	return type(doc) == "table" and type(doc.by) == "table" and doc.by[piece] or nil
end

-- À appeler dans UpdateAsync (peut être rejouée). Rend le document à écrire (nil : rien à écrire) et le numéro,
-- 0 quand la série est complète.
function Series.assign(doc: any, piece: string): (any, number)
	local known = Series.number(doc, piece)
	if known ~= nil then
		return nil, known
	end
	local last = type(doc) == "table" and tonumber(doc.n) or 0
	if last >= Series.MAX then
		return nil, 0
	end
	local by = {}
	if type(doc) == "table" and type(doc.by) == "table" then
		for key, value in doc.by do
			by[key] = value
		end
	end
	by[piece] = last + 1
	return { n = last + 1, by = by }, last + 1
end

return Series
