--!strict
-- Stats automatiques (guide §5) : 1,5 point par niveau partagé entre les six stats, et 1 point de compétence par
-- niveau (1,5 point de stat une fois placé dans l'arbre de la marque). Un profil « converti » garde en base ses
-- seuls points de départ ; ses stats réelles se calculent ici. Logique pure.

local ProgressionData = if script ~= nil
	then require(script.Parent.Parent.data.ProgressionData)
	else (require :: any)("../data/ProgressionData")

local rules = ProgressionData.stats

local StatsAuto = {}

-- L'arbre (logic/ArbreMarque : `totalStats(noeuds)`, `valider(noeuds)`). `nil` : pas encore cherché ;
-- `false` : absent. Les tests y posent un faux arbre.
StatsAuto.arbreMarque = nil :: any

function StatsAuto.arbre(): any
	if StatsAuto.arbreMarque ~= nil then
		return StatsAuto.arbreMarque or nil
	end
	local ok, module = pcall(function()
		return (require :: any)("./ArbreMarque")
	end)
	return if ok then module else nil
end

function StatsAuto.converti(profile: any): boolean
	return type(profile) == "table"
		and type(profile.arbre) == "table"
		and profile.arbre.converti == true
end

-- Valeur d'une stat sans aucun nœud.
function StatsAuto.base(level: number): number
	return rules.startingPointsPerStat + rules.autoPointsPerLevel * level / #rules.names
end

function StatsAuto.pointsCompetence(level: number): number
	return math.floor(rules.skillPointsPerLevel * level)
end

-- Une stat au plus haut : tous les points de compétence dedans.
function StatsAuto.maximum(level: number): number
	return StatsAuto.base(level) + StatsAuto.pointsCompetence(level) * rules.statPointsPerSkillPoint
end

-- `depenses` : points de compétence placés dans l'arbre (comptés par l'arbre). Un niveau perdu laisse une dette
-- que le prochain point gagné rembourse : aucun nœud n'est jamais arraché.
function StatsAuto.dette(profile: any, depenses: number): number
	return math.max(0, depenses - StatsAuto.pointsCompetence(profile.level))
end

function StatsAuto.disponibles(profile: any, depenses: number): number
	return math.max(0, StatsAuto.pointsCompetence(profile.level) - depenses)
end

-- Points de chaque stat, à utiliser à la place de `profile.stats` (copie neuve).
function StatsAuto.stats(profile: any): { [string]: number }
	if not StatsAuto.converti(profile) then
		return table.clone(profile.stats)
	end
	local tree = StatsAuto.arbre()
	local bonus: any = if tree then tree.totalStats(profile.arbre.noeuds) else {}
	local base = StatsAuto.base(profile.level)
	local result: { [string]: number } = {}
	for _, name in rules.names do
		result[name] = base + (bonus[name] or 0)
	end
	return result
end

-- Passe un profil aux stats automatiques, une seule fois. Les anciennes stats sont gardées.
-- Refus : "converti", "arbre_absent" (sans arbre, le joueur perdrait sa force), "profil".
function StatsAuto.convertir(profile: any): (boolean, string?)
	if type(profile) ~= "table" or type(profile.stats) ~= "table" then
		return false, "profil"
	end
	if StatsAuto.converti(profile) then
		return false, "converti"
	end
	if StatsAuto.arbre() == nil then
		return false, "arbre_absent"
	end
	local old = {
		stats = table.clone(profile.stats),
		unspentPoints = profile.unspentPoints,
		level = profile.level,
	}
	for _, name in rules.names do
		profile.stats[name] = rules.startingPointsPerStat
	end
	profile.unspentPoints = 0
	profile.arbre = { converti = true, noeuds = {}, anciennesStats = old }
	return true, nil
end

return StatsAuto
