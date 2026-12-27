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

-- Part maximale de forge effective ajoutée par les stats des matériaux.
Smithing.STATS_BONUS_MAX = 0.05

-- Stats physiques qui comptent selon la pièce forgée.
local function relevantStats(category: string): { string }
	if string.sub(category, 1, 7) == "armure_" then
		return { "durete", "souplesse", "vitalite" }
	elseif string.sub(category, 1, 6) == "batons" then
		return { "conduction" }
	elseif category == "arcs" or category == "arbaletes" then
		return { "souplesse", "durete" }
	end
	return { "tranchant", "durete" }
end

-- Bonus (0 à STATS_BONUS_MAX) : moyenne, pondérée par les quantités, des stats utiles à `category`.
-- `entries` : { { stats = { durete = 0..100, ... }?, count = n }, ... }.
function Smithing.statsBonus(category: string, entries: { any }): number
	local wanted = relevantStats(category)
	local sum, total = 0, 0
	for _, entry in entries do
		for _, name in wanted do
			local value = if entry.stats then entry.stats[name] or 0 else 0
			sum += math.clamp(value, 0, 100) * entry.count
		end
		total += entry.count * #wanted
	end
	if total <= 0 then
		return 0
	end
	return Smithing.STATS_BONUS_MAX * sum / (100 * total)
end

-- Bonus de forge (rareté de l'objet) apporté par un matériau rare, épique ou légendaire.
Smithing.MATERIAL_RARITY_FORGE = { rare = 4, epique = 12, legendaire = 30 } :: { [string]: number }

export type Analysis = {
	level: number, -- niveau moyen des matériaux
	rarityBonus: number, -- forge ajoutée par les matériaux rares
	quality: number, -- multiplicateur de forge effective (matériaux adaptés à la pièce)
}

-- Ce que valent des matériaux pour une pièce : même calcul pour la forge libre et la forge en cinq gestes.
-- `entries` : { { level, rarity, stats?, count } }.
function Smithing.analyse(category: string, entries: { any }): Analysis
	local level, bonus, total = 0, 0, 0
	for _, entry in entries do
		level += entry.level * entry.count
		bonus += (Smithing.MATERIAL_RARITY_FORGE[entry.rarity] or 0) * entry.count
		total += entry.count
	end
	total = math.max(1, total)
	return {
		level = level / total,
		rarityBonus = bonus / total,
		quality = 1 + Smithing.statsBonus(category, entries),
	}
end

Smithing.MAX_ENTRIES = 6
Smithing.MAX_TOTAL = 50

-- "fer_brut:3,lingot_fer:2" -> { {id, count}, ... } ; nil si le texte est invalide.
-- Les doublons ("fer:5,fer:5") sont fusionnés : une seule entrée par matériau, quantités additionnées,
-- pour que le test de stock porte sur le total réel.
function Smithing.parseMaterials(text: string): { { id: string, count: number } }?
	local list = {}
	local total = 0
	for entry in string.gmatch(text, "[^,]+") do
		local id, count = string.match(entry, "^([%w_@]+):(%d+)$")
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

-- Arme d'une catégorie au numéro de modèle donné (1 à 26), quelle que soit sa rareté de catalogue.
function Smithing.pickVariant(weapons: { any }, category: string, variant: number): any?
	local best = nil
	local bestDistance = math.huge
	for _, weapon in weapons do
		if weapon.category == category then
			local distance = math.abs(weapon.itemLevel - variant)
			if distance < bestDistance then
				best, bestDistance = weapon, distance
			end
		end
	end
	return best
end

-- Matière d'armure déduite des matériaux envoyés : tissu et cuir si ce sont les familles dominantes,
-- sinon plaque (minerai, métal, bois, essences...). `families` : famille -> quantité.
function Smithing.armorMaterial(families: { [string]: number }): string
	local tissu, cuir = families.tissu or 0, families.cuir or 0
	local other = 0
	for family, count in families do
		if family ~= "tissu" and family ~= "cuir" then
			other += count
		end
	end
	if tissu > cuir and tissu >= other then
		return "tissu"
	elseif cuir >= tissu and cuir > 0 and cuir >= other then
		return "cuir"
	end
	return "plaque"
end

-- Pièce d'armure d'un emplacement et d'une matière, au niveau le plus proche du niveau visé.
-- Les égalités sont départagées par `rng` (thème au hasard).
function Smithing.pickArmor(
	pieces: { any },
	slot: string,
	material: string?,
	level: number,
	rng: () -> number
): any?
	local best: { any } = {}
	local bestDistance = math.huge
	for _, piece in pieces do
		if piece.slot == slot and (material == nil or piece.material == material) then
			local distance = math.abs(piece.level - level)
			if distance < bestDistance - 1e-9 then
				best, bestDistance = { piece }, distance
			elseif math.abs(distance - bestDistance) < 1e-9 then
				table.insert(best, piece)
			end
		end
	end
	if #best == 0 then
		return nil
	end
	return best[1 + math.floor(rng() * #best) % #best]
end

-- Prix chez le forgeron : 30 Écus au niveau 1, +20 par niveau.
function Smithing.price(itemLevel: number): number
	return 30 + 20 * (itemLevel - 1)
end

-- Prix d'un équipement : le niveau (par dizaines) compte le plus, le modèle (1 à 26) un peu.
function Smithing.priceFor(itemLevel: number, variant: number): number
	return math.floor((30 + 3 * (itemLevel - 1)) * (1 + 0.25 * (variant - 1) / 25))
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
				price = Smithing.priceFor(10, weapon.itemLevel),
			})
		end
	end
	return offers
end

return Smithing
