--!strict
-- Planification du préchargement des assets (logique pure, sans aucune API Roblox, déterministe).
--
-- Le préchargement passe par trois priorités : le critique (interface, sons de combat de base, armes
-- équipées), la zone où se trouve le joueur, puis le reste. Les assets sont envoyés par lots de 25 au
-- plus, sans jamais mélanger deux priorités dans un lot. Un asset qui ne répond pas dans les 8 s est
-- abandonné et remplacé par un repli : le préchargement n'est jamais bloquant.

export type Entry = {
	id: string,
	-- Famille de l'asset : "ui", "combat", "arme", "sfx", "musique", "modele", "texture", "voix"…
	kind: string,
	-- Zone (identifiant de région) à laquelle appartient l'asset ; nil si commun à tout le jeu.
	zone: string?,
	-- Forçage explicite en priorité critique (par exemple une musique de menu).
	critical: boolean?,
}

export type Context = {
	-- Zone courante du joueur ; nil hors continent.
	zone: string?,
	-- Identifiants des armes actuellement équipées, en clés.
	equipped: { [string]: boolean },
}

export type Batch = {
	-- 1 critique, 2 zone courante, 3 reste.
	priority: number,
	ids: { string },
}

export type Progress = {
	total: number,
	loaded: number,
	-- Assets en échec ou abandonnés après le délai : ils comptent comme traités.
	failed: number,
}

local AssetPreload = {}

AssetPreload.BATCH_SIZE = 25
AssetPreload.TIMEOUT_SECONDS = 8

-- Repli par famille : un identifiant toujours disponible, qui remplace un asset indisponible.
-- « silence » ne joue rien ; les autres sont des formes neutres sans son ni image propre.
local FALLBACKS: { [string]: string } = {
	sfx = "silence",
	musique = "silence",
	voix = "silence",
	combat = "silence",
	ui = "ui_neutre",
	modele = "boite_neutre",
	arme = "boite_neutre",
	texture = "texture_unie",
}
local DEFAULT_FALLBACK = "silence"

local function critical(entry: Entry, context: Context): boolean
	if entry.critical == true or entry.kind == "ui" or entry.kind == "combat" then
		return true
	end
	return entry.kind == "arme" and context.equipped[entry.id] == true
end

-- Priorité d'un asset : 1 critique, 2 zone courante, 3 reste.
function AssetPreload.priorityOf(entry: Entry, context: Context): number
	if critical(entry, context) then
		return 1
	end
	if entry.zone ~= nil and entry.zone == context.zone then
		return 2
	end
	return 3
end

-- Découpe la liste en lots. Ignore les entrées mal formées et les doublons ; l'ordre est alphabétique
-- à l'intérieur de chaque priorité, donc identique d'un client à l'autre.
function AssetPreload.plan(manifest: { any }, context: Context): { Batch }
	local byPriority: { [number]: { string } } = { {}, {}, {} }
	local seen: { [string]: boolean } = {}
	for _, raw in manifest do
		if type(raw) ~= "table" or type(raw.id) ~= "string" or raw.id == "" then
			continue
		end
		if seen[raw.id] then
			continue
		end
		seen[raw.id] = true
		local entry: Entry = {
			id = raw.id,
			kind = if type(raw.kind) == "string" then raw.kind else "",
			zone = if type(raw.zone) == "string" then raw.zone else nil,
			critical = if type(raw.critical) == "boolean" then raw.critical else nil,
		}
		local list = byPriority[AssetPreload.priorityOf(entry, context)]
		table.insert(list, entry.id)
	end

	local batches: { Batch } = {}
	for priority = 1, 3 do
		local ids = byPriority[priority]
		table.sort(ids)
		for first = 1, #ids, AssetPreload.BATCH_SIZE do
			local last = math.min(first + AssetPreload.BATCH_SIZE - 1, #ids)
			table.insert(
				batches,
				{ priority = priority, ids = table.move(ids, first, last, 1, {}) }
			)
		end
	end
	return batches
end

-- Identifiant de repli pour une famille. Une famille inconnue prend le silence.
function AssetPreload.fallbackFor(kind: any): string
	if type(kind) ~= "string" then
		return DEFAULT_FALLBACK
	end
	return FALLBACKS[kind] or DEFAULT_FALLBACK
end

-- Vrai une fois le délai d'abandon atteint. Un instant invalide compte comme expiré : on n'attend pas.
function AssetPreload.isExpired(startedAt: any, now: any): boolean
	if
		type(startedAt) ~= "number"
		or type(now) ~= "number"
		or startedAt ~= startedAt
		or now ~= now
	then
		return true
	end
	return now - startedAt >= AssetPreload.TIMEOUT_SECONDS
end

-- Avancement de 0 à 1. Les échecs comptent comme traités, pour qu'un asset manquant ne bloque pas
-- la barre. Sans asset à charger, l'avancement vaut 1.
function AssetPreload.progress(state: Progress): number
	if state.total <= 0 then
		return 1
	end
	local done = math.max(0, state.loaded) + math.max(0, state.failed)
	return math.clamp(done / state.total, 0, 1)
end

return AssetPreload
