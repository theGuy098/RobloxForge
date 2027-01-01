--!strict
-- Succès : suivi de progression, déblocage des paliers et sauvegarde compacte.
-- Logique pure : les données (AchievementData) et la configuration sont injectées, rien n'est lu
-- depuis Roblox. Le branchement au profil (DataStore) se fait côté service.
--
-- Principes :
--  * un palier ne se débloque qu'une fois : il est déduit de la progression, qui ne décroît jamais ;
--  * un montant est un entier positif borné par un plafond par événement (anti-triche) ;
--  * la sauvegarde est un tableau dense d'entiers, une case par succès, dans l'ordre des données.

local Achievements = {}
Achievements.__index = Achievements

export type Tier = { target: number, tier: string, ecus: number }
export type Definition = {
	id: string,
	category: string,
	name: string,
	description: string,
	metric: string,
	hidden: boolean,
	title: string?,
	cosmetic: string?,
	tiers: { Tier },
}
export type Unlock = {
	id: string,
	tier: string,
	ecus: number,
	title: string?,
	cosmetic: string?,
}
export type Progress = {
	current: number,
	tiersUnlocked: number,
	tierCount: number,
	nextTarget: number?,
	completed: boolean,
}

-- Plafond d'un montant unique : protège contre un événement corrompu ou un client qui ment.
-- Au-delà, le montant est ramené à ce plafond (la progression reste donc plausible).
Achievements.DEFAULT_MAX_PER_EVENT = 10000

-- Métriques qui annoncent la valeur ATTEINTE (niveau de forge, armes possédées...) et non un ajout : la
-- progression garde la plus haute valeur reçue.
Achievements.HIGH_WATER = {
	forge_level_reached = true,
	skill_level_reached = true,
	cities_allied = true,
	weapons_owned = true,
	armor_pieces_worn = true,
} :: { [string]: boolean }

-- « Entrée dans une région » : la découverte de la région, et la première fois seulement, un pas de plus pour
-- « Terres connues » (le compte des régions).
local ZONE_ENTERED = "zone_entered"
local DISCOVERY_FAMILY = "zone_discovered"
local DISCOVERY_TOTAL = "zones_discovered"

-- Copie des définitions avec le nom et la description dans la langue affichée (data/textes/Succes). Sans texte
-- pour une clé, celui des données reste. `translate` et `has` : Strings.get et Strings.has.
function Achievements.localize(
	definitions: { any },
	translate: (string) -> string,
	has: (string) -> boolean
): { any }
	local out = {}
	for i, def in definitions do
		local copy = table.clone(def)
		for field, suffix in { name = "nom", description = "desc" } do
			local key = `succes_{def.id}_{suffix}`
			if has(key) then
				copy[field] = translate(key)
			end
		end
		out[i] = copy
	end
	return out
end

-- Succès que ces faits ne feront jamais avancer. `signals` : { stat, key? } que le jeu sait produire ; une
-- entrée `key = "*"` vaut pour toutes les clés.
function Achievements.unwinnable(data: any, signals: { any }): { string }
	local metrics: { [string]: boolean } = {}
	for _, signal in signals do
		local key = signal.key
		metrics[if key then `{signal.stat}:{key}` else signal.stat] = true
	end
	local out: { string } = {}
	for _, def in data.achievements do
		local metric: string = def.metric
		local family = string.match(metric, "^([%w_]+):")
		local reachable = metrics[metric] or (family ~= nil and metrics[family .. ":*"])
		if not reachable and (family == DISCOVERY_FAMILY or metric == DISCOVERY_TOTAL) then
			reachable = metrics[ZONE_ENTERED .. ":*"]
		end
		if not reachable then
			table.insert(out, def.id)
		end
	end
	return out
end

-- Entier fini et non négatif. Les flottants arrondis (1.0) passent, les NaN et l'infini non.
local function isCount(value: any): boolean
	return type(value) == "number"
		and value == value
		and value >= 0
		and value < math.huge
		and math.floor(value) == value
end

-- Nombre de paliers franchis pour une progression donnée. Les paliers sont triés par cible croissante.
local function tiersReached(def: Definition, value: number): number
	local reached = 0
	for _, tier in def.tiers do
		if value >= tier.target then
			reached += 1
		end
	end
	return reached
end

-- Crée le suivi d'un joueur. `savedProgress` est le tableau produit par :serialize() (ou nil).
-- Une case corrompue (valeur non entière, négative ou absente) est ramenée à 0 au lieu de faire échouer
-- le chargement : mieux vaut perdre une progression invalide que bloquer le profil entier.
function Achievements.new(data: any, savedProgress: any?, options: { maxPerEvent: number? }?): any
	local definitions: { Definition } = data.achievements
	local maxPerEvent = Achievements.DEFAULT_MAX_PER_EVENT
	if options ~= nil and options.maxPerEvent ~= nil then
		maxPerEvent = options.maxPerEvent
	end

	local indexById: { [string]: number } = {}
	local indicesByMetric: { [string]: { number } } = {}
	-- Plafond de chaque succès = dernière cible : une progression n'a aucune raison de la dépasser,
	-- et borner ainsi la valeur garde la sauvegarde petite.
	local caps: { number } = {}
	for i, def in definitions do
		indexById[def.id] = i
		local list = indicesByMetric[def.metric]
		if list == nil then
			list = {}
			indicesByMetric[def.metric] = list
		end
		table.insert(list, i)
		caps[i] = def.tiers[#def.tiers].target
	end

	local values: { number } = {}
	for i = 1, #definitions do
		local saved = if type(savedProgress) == "table" then savedProgress[i] else nil
		if isCount(saved) then
			values[i] = math.min(saved :: number, caps[i])
		else
			values[i] = 0
		end
	end

	return setmetatable({
		_definitions = definitions,
		_indexById = indexById,
		_indicesByMetric = indicesByMetric,
		_caps = caps,
		_values = values,
		_maxPerEvent = maxPerEvent,
	}, Achievements)
end

-- Enregistre `amount` pour la métrique `metric` (et la clé optionnelle `key`, ex. "boss_killed" + "vieux_crabe_roi").
-- Renvoie la liste des paliers franchis par cet appel, et une raison si le montant a été refusé.
-- Un montant nul ne fait rien et ne signale rien : c'est un cas normal (ex. monstre sans butin).
function Achievements:record(metric: string, amount: any, key: string?): ({ Unlock }, string?)
	if type(metric) ~= "string" or metric == "" then
		return {}, "metric_invalid"
	end
	if not isCount(amount) then
		return {}, "amount_invalid"
	end
	if amount == 0 then
		return {}, nil
	end
	local value = math.min(amount :: number, self._maxPerEvent)
	if metric == ZONE_ENTERED then
		local index = self._indicesByMetric[`{DISCOVERY_FAMILY}:{key}`]
		if index == nil then
			return {}, "unknown_metric"
		end
		if self._values[index[1]] > 0 then
			return {}, nil
		end
		local unlocks = self:record(DISCOVERY_FAMILY, 1, key)
		for _, unlock in (self:record(DISCOVERY_TOTAL, 1)) do
			table.insert(unlocks, unlock)
		end
		return unlocks, nil
	end

	local fullMetric = metric
	if key ~= nil then
		if type(key) ~= "string" or key == "" then
			return {}, "key_invalid"
		end
		fullMetric = metric .. ":" .. key
	end
	local indices = self._indicesByMetric[fullMetric]
	if indices == nil then
		return {}, "unknown_metric"
	end

	local unlocks: { Unlock } = {}
	for _, i in indices do
		local def = self._definitions[i]
		local before = self._values[i]
		local raised = if Achievements.HIGH_WATER[metric]
			then math.max(before, value)
			else before + value
		local after = math.min(raised, self._caps[i])
		self._values[i] = after
		-- Un palier est franchi quand la progression passe de sous la cible à au-dessus : il ne peut
		-- donc être annoncé qu'une seule fois, même si la même métrique est enregistrée à nouveau.
		for t, tier in def.tiers do
			if before < tier.target and after >= tier.target then
				local isLast = t == #def.tiers
				table.insert(unlocks, {
					id = def.id,
					tier = tier.tier,
					ecus = tier.ecus,
					title = if isLast then def.title else nil,
					cosmetic = if isLast then def.cosmetic else nil,
				})
			end
		end
	end
	return unlocks, nil
end

-- Avancement d'un succès. Renvoie nil pour un identifiant inconnu.
function Achievements:progress(id: string): Progress?
	local i = self._indexById[id]
	if i == nil then
		return nil
	end
	local def = self._definitions[i]
	local current = self._values[i]
	local reached = tiersReached(def, current)
	local nextTier = def.tiers[reached + 1]
	return {
		current = current,
		tiersUnlocked = reached,
		tierCount = #def.tiers,
		nextTarget = if nextTier ~= nil then nextTier.target else nil,
		completed = reached == #def.tiers,
	}
end

-- Bilan global, prêt pour un écran de succès. Les succès cachés non débloqués restent comptés
-- dans `total` mais l'interface décide de ne pas les montrer (champ `hidden` de chaque définition).
function Achievements:summary(): any
	local byCategory: { [string]: { total: number, unlocked: number } } = {}
	local totalTiers = 0
	local tiersUnlocked = 0
	local started = 0
	local completed = 0
	for i, def in self._definitions do
		local reached = tiersReached(def, self._values[i])
		local bucket = byCategory[def.category]
		if bucket == nil then
			bucket = { total = 0, unlocked = 0 }
			byCategory[def.category] = bucket
		end
		bucket.total += 1
		if reached > 0 then
			bucket.unlocked += 1
			started += 1
		end
		if reached == #def.tiers then
			completed += 1
		end
		totalTiers += #def.tiers
		tiersUnlocked += reached
	end
	return {
		total = #self._definitions,
		started = started,
		completed = completed,
		tiersUnlocked = tiersUnlocked,
		totalTiers = totalTiers,
		byCategory = byCategory,
	}
end

-- Sauvegarde compacte : un entier par succès, dans l'ordre des données. Les zéros en fin de tableau
-- sont retirés. Les paliers ne sont pas stockés : ils se déduisent de la progression.
function Achievements:serialize(): { number }
	local out: { number } = {}
	for i = 1, #self._definitions do
		out[i] = self._values[i]
	end
	local last = #out
	while last > 0 and out[last] == 0 do
		table.remove(out, last)
		last -= 1
	end
	return out
end

-- Vérifie les données contre les références du jeu. `catalog` fournit les identifiants réels :
--   bossIds, zoneIds (Bestiary), sources (GatherData.kinds[*].source).
-- Renvoie la liste des problèmes trouvés (vide si tout est correct).
function Achievements.validate(data: any, catalog: any): { string }
	local problems: { string } = {}
	local seen: { [string]: boolean } = {}
	local categories: { [string]: boolean } = {}
	for _, c in data.categories do
		categories[c] = true
	end
	local tierOrder: { [string]: number } = {}
	for rank, name in data.tierOrder do
		tierOrder[name] = rank
	end

	for _, def in data.achievements do
		local where = tostring(def.id)
		if type(def.id) ~= "string" or string.match(def.id, "^[a-z][a-z0-9_]*$") == nil then
			table.insert(problems, where .. " : identifiant invalide")
		elseif seen[def.id] then
			table.insert(problems, where .. " : identifiant en double")
		end
		seen[def.id] = true
		if not categories[def.category] then
			table.insert(problems, where .. " : catégorie inconnue")
		end
		if type(def.name) ~= "string" or def.name == "" then
			table.insert(problems, where .. " : nom vide")
		end
		if type(def.description) ~= "string" or #def.description == 0 or #def.description > 90 then
			table.insert(problems, where .. " : description absente ou trop longue")
		end
		if type(def.metric) ~= "string" or def.metric == "" then
			table.insert(problems, where .. " : métrique vide")
		end
		if #def.tiers == 0 then
			table.insert(problems, where .. " : aucun palier")
		end
		local previous = 0
		for _, tier in def.tiers do
			if not isCount(tier.target) or tier.target <= 0 then
				table.insert(problems, where .. " : cible de palier invalide")
			elseif tier.target <= previous then
				table.insert(problems, where .. " : cibles non croissantes")
			end
			previous = tier.target
			if tierOrder[tier.tier] == nil then
				table.insert(
					problems,
					where .. " : nom de palier inconnu (" .. tostring(tier.tier) .. ")"
				)
			end
			if not isCount(tier.ecus) then
				table.insert(problems, where .. " : écus de palier invalides")
			end
		end

		-- Références aux objets réels : un succès qui pointe vers un boss ou une zone inexistant ne se
		-- débloquerait jamais, sans aucun message d'erreur côté joueur.
		local prefix: string = def.metric
		local ref: string? = nil
		local matchedPrefix, matchedRef = string.match(def.metric, "^([%w_]+):(.+)$")
		if matchedPrefix ~= nil and matchedRef ~= nil then
			prefix = matchedPrefix
			ref = matchedRef
		end
		if string.sub(prefix, 1, 5) == "boss_" and catalog.bossIds[ref] == nil then
			table.insert(problems, where .. " : boss inconnu (" .. tostring(ref) .. ")")
		elseif string.sub(prefix, 1, 5) == "zone_" and catalog.zoneIds[ref] == nil then
			table.insert(problems, where .. " : zone inconnue (" .. tostring(ref) .. ")")
		elseif prefix == "materials_gathered" and ref ~= nil and catalog.sources[ref] == nil then
			table.insert(
				problems,
				where .. " : source de matériau inconnue (" .. tostring(ref) .. ")"
			)
		end
	end
	return problems
end

return Achievements
