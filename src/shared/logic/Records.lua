--!strict
-- Classements courts de la Salle des Chroniques, écrits dans un magasin commun. Logique pure : le document est
-- `{ list = { { u, s, n, j, ... } } }`, trié du plus haut au plus bas, une ligne par `u`.

export type Entry = { u: string, s: number, [string]: any }

local Records = {}

-- Vrai si `entry` changerait le classement (nouvelle place, ou meilleur score pour la même clé).
function Records.improves(doc: any, entry: Entry, size: number): boolean
	local list = type(doc) == "table" and type(doc.list) == "table" and doc.list or {}
	for _, row in list do
		if row.u == entry.u then
			return entry.s > row.s
		end
	end
	local last = list[size]
	return #list < size or entry.s > last.s
end

-- Nouveau document avec `entry` à sa place, ou nil s'il n'y a rien à changer (rien n'est alors écrit).
function Records.merge(doc: any, entry: Entry, size: number): any
	if not Records.improves(doc, entry, size) then
		return nil
	end
	local list = {}
	if type(doc) == "table" and type(doc.list) == "table" then
		for _, row in doc.list do
			if row.u ~= entry.u then
				table.insert(list, row)
			end
		end
	end
	-- À égalité, le premier arrivé reste devant.
	local at = #list + 1
	for index, row in list do
		if entry.s > row.s then
			at = index
			break
		end
	end
	table.insert(list, at, entry)
	while #list > size do
		table.remove(list)
	end
	return { list = list }
end

return Records
