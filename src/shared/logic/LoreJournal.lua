--!strict
-- Journal de lore (logique pure, aucune API Roblox). Le journal est un catalogue d'entrées (le bestiaire
-- illustré, généré depuis shared/data/Bestiary, plus des entrées fournies par l'appelant) et un état qui ne
-- retient que les identifiants débloqués. Les fonctions ne modifient jamais l'état reçu.
--
-- Le texte du bestiaire n'utilise que des champs existants (nom, zone, niveaux, silhouette, traits, taille,
-- variante) : aucun fait n'est inventé. La sérialisation range les déblocages dans un bitset compact.

local LoreJournal = {}

-- Liste lue sans risque : une liste absente se lit comme une liste vide.
local function items<T>(list: { T }?): { T }
	return list or {}
end

export type Entry = {
	id: string,
	category: string,
	name: string,
	note: string,
	-- Zone de chasse (bestiaire) ou lieu de l'entrée.
	habitat: string?,
	-- Identifiant de monstre auquel l'entrée se rattache (bestiaire ou entrée liée).
	monster: string?,
}

export type Catalog = {
	-- Entrées triées par identifiant : l'ordre fixe sert au bitset de sérialisation.
	entries: { Entry },
	byId: { [string]: Entry },
	index: { [string]: number },
}

export type State = { unlocked: { [string]: boolean } }

-- Un élément de liste : l'entrée et son état. Une entrée verrouillée reste listée, mais sans sa recherche.
export type Listing = { entry: Entry, unlocked: boolean }

-- Catégories, dans l'ordre d'affichage. Le bestiaire vient de Bestiary ; les autres sont fournies à l'appelant.
LoreJournal.CATEGORIES = { "bestiaire", "lieux", "personnages", "objets_legendaires", "livres" }
LoreJournal.CATEGORY_NAMES = {
	bestiaire = "Bestiaire",
	lieux = "Lieux",
	personnages = "Personnages",
	objets_legendaires = "Objets légendaires",
	livres = "Livres",
}

-- Alphabet du bitset : 64 caractères, six entrées par caractère. Préfixe de version pour les évolutions.
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local FORMAT_PREFIX = "L1:"

-- Lettres accentuées (minuscules et majuscules) ramenées à leur forme simple, pour la recherche.
local ACCENTS: { [string]: string } = {
	["à"] = "a",
	["â"] = "a",
	["ä"] = "a",
	["À"] = "a",
	["Â"] = "a",
	["ç"] = "c",
	["Ç"] = "c",
	["é"] = "e",
	["è"] = "e",
	["ê"] = "e",
	["ë"] = "e",
	["É"] = "e",
	["È"] = "e",
	["Ê"] = "e",
	["î"] = "i",
	["ï"] = "i",
	["Î"] = "i",
	["ô"] = "o",
	["ö"] = "o",
	["Ô"] = "o",
	["ù"] = "u",
	["û"] = "u",
	["ü"] = "u",
	["Û"] = "u",
	["Ù"] = "u",
	["ÿ"] = "y",
	["œ"] = "oe",
	["Œ"] = "oe",
	["æ"] = "ae",
	["Æ"] = "ae",
	["’"] = "'",
}

-- Forme de comparaison d'un texte : minuscules, accents retirés, espaces réduits.
-- « Brèchemoulin » et « brechemoulin » donnent la même chaîne.
function LoreJournal.normalize(text: string): string
	local out = string.lower(text)
	for accented, plain in ACCENTS do
		out = (string.gsub(out, accented, plain))
	end
	out = string.gsub(out, "%s+", " ")
	return (string.gsub(out, "^ ", ""))
end

local function traits(features: { string }?): string
	local names = {}
	for _, feature in items(features) do
		table.insert(names, (string.gsub(feature, "_", " ")))
	end
	if #names == 0 then
		return "aucun trait notable"
	end
	return table.concat(names, ", ")
end

-- Entrées du bestiaire : une par espèce et une par boss, datées de leur zone. Chaque texte reprend les
-- champs du Bestiary tels quels ; le niveau d'un boss vient de Bestiary.bossLevelOffset.
local function bestiaryEntries(bestiary: any): { Entry }
	local speciesName: { [string]: string } = {}
	for _, zone in bestiary.zones do
		for _, species in zone.species do
			speciesName[species.id] = species.name
		end
	end

	local out: { Entry } = {}
	for _, zone in bestiary.zones do
		for _, species in zone.species do
			table.insert(out, {
				id = "monstre:" .. species.id,
				category = "bestiaire",
				name = species.name,
				habitat = zone.name,
				monster = species.id,
				note = string.format(
					"Espèce de « %s », niveaux %s à %s. Silhouette : %s. Traits : %s. Taille : environ %.1f studs.",
					zone.name,
					tostring(zone.minLevel),
					tostring(zone.maxLevel),
					species.silhouette,
					traits(species.features),
					species.size
				),
			})
		end
		for _, boss in zone.bosses or {} do
			local level = zone.maxLevel + bestiary.bossLevelOffset
			local note = string.format(
				"Boss de « %s », vers le niveau %s. Silhouette : %s. Traits : %s. Taille : environ %.1f studs.",
				zone.name,
				tostring(level),
				boss.silhouette,
				traits(boss.features),
				boss.size
			)
			if boss.variantOf ~= nil then
				note ..= " Variante de « " .. (speciesName[boss.variantOf] or boss.variantOf) .. " »."
			end
			table.insert(out, {
				id = "monstre:" .. boss.id,
				category = "bestiaire",
				name = boss.name,
				habitat = zone.name,
				monster = boss.id,
				note = note,
			})
		end
	end
	return out
end

-- Catalogue : bestiaire plus entrées fournies. Renvoie aussi les défauts (identifiants en double, champs
-- vides, catégories inconnues ou réservées), sans les entrées refusées.
function LoreJournal.catalog(bestiary: any, extras: { Entry }?): (Catalog, { string })
	local problems: { string } = {}
	local known: { [string]: boolean } = {}
	for _, category in LoreJournal.CATEGORIES do
		known[category] = true
	end

	local all: { Entry } = {}
	local byId: { [string]: Entry } = {}
	local function add(entry: Entry, origin: string)
		if byId[entry.id] ~= nil then
			table.insert(problems, origin .. " : identifiant en double « " .. entry.id .. " »")
			return
		end
		byId[entry.id] = entry
		table.insert(all, entry)
	end

	for _, entry in bestiaryEntries(bestiary) do
		add(entry, "bestiaire")
	end
	for _, entry in items(extras) do
		local where = "entrée « " .. tostring(entry.id) .. " »"
		if type(entry.id) ~= "string" or entry.id == "" then
			table.insert(problems, "entrée sans identifiant")
		elseif not known[entry.category] then
			table.insert(problems, where .. " : catégorie inconnue")
		elseif entry.category == "bestiaire" then
			table.insert(
				problems,
				where .. " : la catégorie bestiaire vient des données du Bestiary"
			)
		elseif
			type(entry.name) ~= "string"
			or entry.name == ""
			or type(entry.note) ~= "string"
			or entry.note == ""
		then
			table.insert(problems, where .. " : nom ou texte vide")
		else
			add(entry, where)
		end
	end

	table.sort(all, function(a: Entry, b: Entry): boolean
		return a.id < b.id
	end)
	local index: { [string]: number } = {}
	for position, entry in all do
		index[entry.id] = position
	end
	table.sort(problems)
	return { entries = all, byId = byId, index = index }, problems
end

function LoreJournal.emptyState(): State
	return { unlocked = {} }
end

function LoreJournal.isUnlocked(state: State, entryId: string): boolean
	return state.unlocked[entryId] == true
end

-- Débloque une entrée. Renvoie le nouvel état, un booléen (vrai si le déblocage est nouveau) et le motif de refus.
function LoreJournal.unlock(
	state: State,
	entryId: string,
	catalog: Catalog
): (State, boolean, string?)
	if catalog.byId[entryId] == nil then
		return state, false, "entry_unknown"
	end
	if state.unlocked[entryId] then
		return state, false, "already_unlocked"
	end
	local unlocked = table.clone(state.unlocked)
	unlocked[entryId] = true
	return { unlocked = unlocked }, true, nil
end

-- Avancement par catégorie : entrées débloquées et total. Toutes les catégories sont présentes, même vides.
function LoreJournal.progress(
	state: State,
	catalog: Catalog
): { [string]: { unlocked: number, total: number } }
	local out: { [string]: { unlocked: number, total: number } } = {}
	for _, category in LoreJournal.CATEGORIES do
		out[category] = { unlocked = 0, total = 0 }
	end
	for _, entry in catalog.entries do
		local line = out[entry.category]
		if line ~= nil then
			line.total += 1
			if state.unlocked[entry.id] then
				line.unlocked += 1
			end
		end
	end
	return out
end

-- Entrées liées à un monstre (son fiche du bestiaire, et les entrées qui le citent), triées par identifiant.
function LoreJournal.entriesFor(monsterId: string, catalog: Catalog): { Entry }
	local out: { Entry } = {}
	for _, entry in catalog.entries do
		if entry.monster == monsterId then
			table.insert(out, entry)
		end
	end
	return out
end

-- Liste pour l'interface. Options :
--  category : ne garde que cette catégorie ;
--  query : texte cherché dans le nom et le texte des entrées DÉBLOQUÉES seulement (rien ne fuite) ;
--  sort : "name" (défaut, ordre alphabétique normalisé) ou "category" (ordre des catégories, puis nom).
function LoreJournal.list(
	state: State,
	catalog: Catalog,
	options: { category: string?, query: string?, sort: string? }?
): { Listing }
	local opts: { category: string?, query: string?, sort: string? } = options or {}
	local needle = if opts.query ~= nil and opts.query ~= ""
		then LoreJournal.normalize(opts.query)
		else nil
	local rank: { [string]: number } = {}
	for position, category in LoreJournal.CATEGORIES do
		rank[category] = position
	end

	local out: { Listing } = {}
	for _, entry in catalog.entries do
		if opts.category ~= nil and entry.category ~= opts.category then
			continue
		end
		local unlocked = state.unlocked[entry.id] == true
		if needle ~= nil then
			if not unlocked then
				continue
			end
			local haystack = LoreJournal.normalize(entry.name .. " " .. entry.note)
			if string.find(haystack, needle, 1, true) == nil then
				continue
			end
		end
		table.insert(out, { entry = entry, unlocked = unlocked })
	end

	local byCategory = opts.sort == "category"
	table.sort(out, function(a: Listing, b: Listing): boolean
		if byCategory and a.entry.category ~= b.entry.category then
			return rank[a.entry.category] < rank[b.entry.category]
		end
		local left = LoreJournal.normalize(a.entry.name)
		local right = LoreJournal.normalize(b.entry.name)
		if left ~= right then
			return left < right
		end
		return a.entry.id < b.entry.id
	end)
	return out
end

-- Sérialisation compacte : un bit par entrée du catalogue, six bits par caractère. Un catalogue qui
-- grandit ne casse pas les sauvegardes : les nouvelles entrées sont simplement verrouillées.
function LoreJournal.serialize(state: State, catalog: Catalog): string
	local count = #catalog.entries
	local chars = {}
	for first = 1, count, 6 do
		local value = 0
		for bit = 0, 5 do
			local entry = catalog.entries[first + bit]
			if entry ~= nil and state.unlocked[entry.id] then
				value += 2 ^ bit
			end
		end
		table.insert(chars, string.sub(ALPHABET, value + 1, value + 1))
	end
	return FORMAT_PREFIX .. table.concat(chars)
end

-- Relit une sauvegarde. Renvoie l'état et un motif quand le texte est invalide (état vide dans ce cas).
function LoreJournal.deserialize(text: string, catalog: Catalog): (State, string?)
	if string.sub(text, 1, #FORMAT_PREFIX) ~= FORMAT_PREFIX then
		return LoreJournal.emptyState(), "format_inconnu"
	end
	local body = string.sub(text, #FORMAT_PREFIX + 1)
	local expected = math.ceil(#catalog.entries / 6)
	if #body ~= expected then
		return LoreJournal.emptyState(), "longueur_invalide"
	end
	local unlocked: { [string]: boolean } = {}
	for position = 1, #body do
		local found = string.find(ALPHABET, string.sub(body, position, position), 1, true)
		if found == nil then
			return LoreJournal.emptyState(), "caractere_invalide"
		end
		local value = found - 1
		for bit = 0, 5 do
			local entry = catalog.entries[(position - 1) * 6 + bit + 1]
			if entry ~= nil and value % (2 ^ (bit + 1)) >= 2 ^ bit then
				unlocked[entry.id] = true
			end
		end
	end
	return { unlocked = unlocked }, nil
end

return LoreJournal
