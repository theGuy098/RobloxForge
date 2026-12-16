--!strict
-- Forge libre (sans recette) et achat chez le forgeron. Logique pure.
-- Le joueur envoie des matériaux ; le niveau visé vient du niveau moyen des matériaux et de la forge ;
-- la rareté est tirée par Forge ; l'arme est choisie dans la catégorie, à la rareté tirée, au niveau visé.

local Smithing = {}

-- Catégories techniques : leurs armes sont un peu plus fortes (niveau visé relevé).
Smithing.hardness = {
	batons_damnes = 2,
	batons_lumiere = 2,
	batons_feu = 1,
	batons_givre = 1,
	arbaletes = 1,
	arcs = 1,
}

Smithing.MAX_ENTRIES = 6
Smithing.MAX_TOTAL = 50

-- "fer_brut:3,lingot_fer:2" -> { {id, count}, ... } ; nil si le texte est invalide.
-- Les doublons ("fer:5,fer:5") sont fusionnés : une seule entrée par matériau, quantités additionnées,
-- pour que le test de stock porte sur le total réel.
function Smithing.parseMaterials(text: string): { { id: string, count: number } }?
	local list = {}
	local total = 0
	for entry in string.gmatch(text, "[^,]+") do
		local id, count = string.match(entry, "^([%w_]+):(%d+)$")
		if id == nil or count == nil then
			return nil
		end
		local n = tonumber(count) or 0
		if n < 1 or n > Smithing.MAX_TOTAL then
			return nil
		end
		total += n
		table.insert(list, { id = id, count = n })
	end
	if #list == 0 or #list > Smithing.MAX_ENTRIES or total > Smithing.MAX_TOTAL then
		return nil
	end
	local merged = {}
	local byId: { [string]: { id: string, count: number } } = {}
	for _, entry in list do
		local seen = byId[entry.id]
		if seen then
			seen.count += entry.count
		else
			local copy = { id = entry.id, count = entry.count }
			byId[entry.id] = copy
			table.insert(merged, copy)
		end
	end
	return merged
end

-- Arme de la catégorie et de la rareté la plus proche du niveau visé (sans dépasser fortement).
function Smithing.pickWeapon(
	weapons: { any },
	category: string,
	rarity: string,
	level: number
): any?
	local best = nil
	local bestDistance = math.huge
	for _, weapon in weapons do
		if weapon.category == category and weapon.rarity == rarity then
			local distance = math.abs(weapon.itemLevel - level)
			if weapon.itemLevel > level then
				distance += 0.5
			end
			if distance < bestDistance then
				best, bestDistance = weapon, distance
			end
		end
	end
	return best
end

-- Prix chez le forgeron : 30 Écus au niveau 1, +20 par niveau.
function Smithing.price(itemLevel: number): number
	return 30 + 20 * (itemLevel - 1)
end

-- Offres du forgeron : les 3 armes communes les plus simples de chaque catégorie.
function Smithing.shopOffers(weapons: { any }, categories: { string }): { any }
	local offers = {}
	for _, category in categories do
		local common = {}
		for _, weapon in weapons do
			if weapon.category == category and weapon.rarity == "commun" then
				table.insert(common, weapon)
			end
		end
		table.sort(common, function(a, b)
			return a.itemLevel < b.itemLevel
		end)
		for index = 1, math.min(3, #common) do
			local weapon = common[index]
			table.insert(offers, {
				id = weapon.id,
				name = weapon.name,
				category = category,
				itemLevel = weapon.itemLevel,
				price = Smithing.price(weapon.itemLevel),
			})
		end
	end
	return offers
end

return Smithing
