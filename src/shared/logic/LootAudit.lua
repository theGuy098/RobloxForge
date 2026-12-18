--!strict
-- Audit du butin (logique pure) : transforme des échantillons de tirages (produits par le script Lune
-- tools/lune/audit_butin à partir des VRAIES tables du jeu) en taux, espérances et anomalies.
-- Aucune donnée de jeu n'est lue ici : ce module ne fait que des calculs, testables avec des entrées fabriquées.
--
-- Un échantillon (`Sample`) décrit une source (monstre, boss, coffre) sur `trials` tirages :
--   withAny / withEquipment : nombre de tirages qui ont donné au moins un objet / un équipement ;
--   equipmentItems / materialUnits : nombre total d'équipements / d'unités de matériau donnés ;
--   ecus, value : totaux en écus (écus donnés, puis écus donnés + valeur estimée des objets) ;
--   equipmentShares / materialShares : part de chaque rareté (table exacte, calculée analytiquement).
-- Les parts sont analytiques car les raretés rares (0,01 %) ne se mesurent pas par échantillonnage.

local LootAudit = {}

export type Sample = {
	id: string,
	label: string,
	kind: string,
	level: number,
	trials: number,
	withAny: number,
	withEquipment: number,
	equipmentItems: number,
	materialUnits: number,
	ecus: number,
	value: number,
	equipmentShares: { [string]: number },
	materialShares: { [string]: number },
	-- Valeur moyenne d'un monstre normal de même niveau (pour les boss) : nil ailleurs.
	referenceValue: number?,
}

export type Row = {
	id: string,
	label: string,
	kind: string,
	level: number,
	trials: number,
	pAnything: number,
	pEquipment: number,
	itemsPerTrial: number,
	materialsPerTrial: number,
	equipmentRate: { [string]: number },
	materialRate: { [string]: number },
	equipmentTries: { [string]: number },
	materialTries: { [string]: number },
	meanEcus: number,
	meanValue: number,
	referenceValue: number?,
}

export type Anomaly = { severity: string, source: string, message: string }

LootAudit.RARITIES = { "commun", "rare", "epique", "legendaire" }
-- Au-delà de ce nombre moyen de sources, une rareté est « inatteignable en pratique » : un joueur
-- qui fait une source toutes les minutes y passerait plus de 16 heures de jeu en moyenne.
LootAudit.CAP_TRIES = 1000
-- Raretés rares, vérifiées au niveau de tout le jeu (et non source par source).
LootAudit.SCARCE = { "epique", "legendaire" }
-- Un monstre normal doit lâcher au moins ce nombre de matériaux par tirage en moyenne ; en dessous,
-- le catalogue n'a plus de matériau au niveau de ce monstre (fourchette de niveaux dépassée).
LootAudit.MIN_MONSTER_UNITS = 0.1
-- Ordre de gravité des anomalies, du plus au moins grave.
LootAudit.SEVERITY_RANK = { grave = 1, moyenne = 2, faible = 3 }

-- Nombre écrit avec une virgule décimale, comme dans les documents du projet.
local function decimal(value: number, digits: number): string
	return (string.gsub(string.format("%." .. digits .. "f", value), "%.", ","))
end

-- Nombre moyen d'essais avant d'obtenir un événement de probabilité `p` par essai (espérance géométrique).
function LootAudit.expectedTries(p: number): number
	if p <= 0 then
		return math.huge
	end
	return 1 / p
end

-- Parts normalisées (somme 1) d'une table de poids sur les quatre raretés. Les poids sont ceux du jeu.
function LootAudit.shares(weights: { [string]: number }): { [string]: number }
	local total = 0
	for _, rarity in LootAudit.RARITIES do
		total += weights[rarity] or 0
	end
	local out: { [string]: number } = {}
	for _, rarity in LootAudit.RARITIES do
		out[rarity] = if total > 0 then (weights[rarity] or 0) / total else 0
	end
	return out
end

-- Ligne de rapport d'une source : taux par tirage, tentatives attendues, espérances en écus et en valeur.
function LootAudit.summarize(sample: Sample): Row
	if sample.trials <= 0 then
		error(`audit : aucun tirage pour « {sample.id} »`, 0)
	end
	local trials = sample.trials
	local equipmentRate: { [string]: number } = {}
	local materialRate: { [string]: number } = {}
	local equipmentTries: { [string]: number } = {}
	local materialTries: { [string]: number } = {}
	local itemsPerTrial = sample.equipmentItems / trials
	local materialsPerTrial = sample.materialUnits / trials
	for _, rarity in LootAudit.RARITIES do
		-- Taux par tirage = objets par tirage x part de la rareté : exact même quand la part est minuscule.
		equipmentRate[rarity] = itemsPerTrial * (sample.equipmentShares[rarity] or 0)
		materialRate[rarity] = materialsPerTrial * (sample.materialShares[rarity] or 0)
		equipmentTries[rarity] = LootAudit.expectedTries(equipmentRate[rarity])
		materialTries[rarity] = LootAudit.expectedTries(materialRate[rarity])
	end
	return {
		id = sample.id,
		label = sample.label,
		kind = sample.kind,
		level = sample.level,
		trials = trials,
		pAnything = sample.withAny / trials,
		pEquipment = sample.withEquipment / trials,
		itemsPerTrial = itemsPerTrial,
		materialsPerTrial = materialsPerTrial,
		equipmentRate = equipmentRate,
		materialRate = materialRate,
		equipmentTries = equipmentTries,
		materialTries = materialTries,
		meanEcus = sample.ecus / trials,
		meanValue = sample.value / trials,
		referenceValue = sample.referenceValue,
	}
end

-- Part qu'une rareté doit avoir dans les objets d'équipement pour tomber en `target` tirages en moyenne
-- (pour les recommandations chiffrées) : 1 / (target x objets par tirage), plafonnée à 1.
function LootAudit.requiredShare(target: number, itemsPerTrial: number): number
	if target <= 0 or itemsPerTrial <= 0 then
		error("audit : cible et objets par tirage doivent être positifs", 0)
	end
	return math.min(1, 1 / (target * itemsPerTrial))
end

-- Anomalies, classées par gravité puis par source :
--   - coffres : la valeur moyenne, les écus moyens et la chance d'équipement doivent croître de commun à légendaire ;
--   - boss : sa valeur moyenne ne doit pas être inférieure à celle d'un monstre normal de même niveau ;
--   - monstre normal : il doit encore lâcher des matériaux (fourchette de niveaux couverte par le catalogue) ;
--   - équipement : une rareté jamais produite par une source (grave) ; épique et légendaire hors d'atteinte
--     de toutes les sources, c'est-à-dire plus de CAP_TRIES essais pour la meilleure (moyenne).
function LootAudit.findAnomalies(rows: { Row }): { Anomaly }
	local anomalies: { Anomaly } = {}
	local function add(severity: string, source: string, message: string)
		table.insert(anomalies, { severity = severity, source = source, message = message })
	end

	local chests: { Row } = {}
	for _, row in rows do
		if row.kind == "coffre" then
			table.insert(chests, row)
		end
	end
	-- Coffres classés par rareté, dans l'ordre commun -> légendaire : pour un coffre, `id` vaut la rareté.
	table.sort(chests, function(a, b)
		return (table.find(LootAudit.RARITIES, a.id) or 0)
			< (table.find(LootAudit.RARITIES, b.id) or 0)
	end)
	for index = 1, #chests - 1 do
		local lower, higher = chests[index], chests[index + 1]
		if higher.meanValue <= lower.meanValue then
			add(
				"grave",
				higher.label,
				`« {higher.label} » vaut en moyenne {decimal(higher.meanValue, 1)} écus, au plus que « {lower.label} » ({decimal(
					lower.meanValue,
					1
				)})`
			)
		end
		if higher.meanEcus <= lower.meanEcus then
			add(
				"moyenne",
				higher.label,
				`écus moyens de « {higher.label} » non supérieurs à « {lower.label} »`
			)
		end
		if higher.pEquipment < lower.pEquipment then
			add(
				"moyenne",
				higher.label,
				`« {higher.label} » donne moins souvent un équipement que « {lower.label} »`
			)
		end
	end

	for _, row in rows do
		if
			row.kind == "boss"
			and row.referenceValue ~= nil
			and row.meanValue < row.referenceValue
		then
			add(
				"grave",
				row.label,
				`le boss donne {decimal(row.meanValue, 1)} écus en moyenne, moins qu'un monstre normal de niveau {row.level} ({decimal(
					row.referenceValue,
					1
				)})`
			)
		end
		-- Une source sans équipement (monstre normal) n'a pas de raretés d'équipement à contrôler.
		if row.kind ~= "monstre" then
			for _, rarity in LootAudit.RARITIES do
				if row.equipmentRate[rarity] <= 0 then
					add("grave", row.label, `rareté « {rarity} » jamais produite`)
				end
			end
		end
	end

	for _, row in rows do
		if row.kind == "monstre" and row.materialsPerTrial < LootAudit.MIN_MONSTER_UNITS then
			add(
				"moyenne",
				row.label,
				`quasi aucun matériau par tirage ({decimal(row.materialsPerTrial, 2)}) : aucun matériau du catalogue ne couvre ce niveau`
			)
		end
	end

	-- Raretés rares : elles ne doivent pas être hors d'atteinte de TOUTES les sources. Un coffre commun
	-- ne donne pas de légendaire par conception ; ce qui compte, c'est la meilleure source du jeu.
	for _, rarity in LootAudit.SCARCE do
		local bestTries = math.huge
		local bestLabel = nil
		for _, row in rows do
			if row.kind ~= "monstre" and row.equipmentTries[rarity] < bestTries then
				bestTries = row.equipmentTries[rarity]
				bestLabel = row.label
			end
		end
		if bestLabel ~= nil and bestTries > LootAudit.CAP_TRIES then
			add(
				"moyenne",
				"Tout le jeu",
				`« {rarity} » inatteignable : la meilleure source ({bestLabel}) tombe en {decimal(
					bestTries,
					0
				)} essais en moyenne`
			)
		end
	end

	table.sort(anomalies, function(a, b)
		local rankA, rankB =
			LootAudit.SEVERITY_RANK[a.severity], LootAudit.SEVERITY_RANK[b.severity]
		if rankA ~= rankB then
			return rankA < rankB
		end
		if a.source ~= b.source then
			return a.source < b.source
		end
		return a.message < b.message
	end)
	return anomalies
end

return LootAudit
