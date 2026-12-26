--!strict
-- Création de personnage : validation du nom, choix de la classe de départ et de l'apparence,
-- valeurs par défaut, tirage déterministe et récapitulatif en français.
-- Logique pure : aucun service Roblox. Le tirage part d'une graine entière (jamais de math.random),
-- pour qu'une même graine donne toujours le même personnage, ce que les tests vérifient.

local ClassData = require("../data/ClassData")
local ProgressionData = require("../data/ProgressionData")
local ArmorData = require("../data/ArmorData")
local Strings = require("../data/Strings")
local Classes = require("./Classes")

export type Look = {
	material: string, -- tissu | cuir | plaque (ArmorData.materials)
	theme: string, -- identifiant de thème (ArmorData.themes)
}

export type Choices = {
	name: string,
	classId: string,
	look: Look,
}

export type Problem = {
	field: string,
	code: string,
	message: string,
}

local CharacterCreation = {}

CharacterCreation.NAME_MIN = 3
CharacterCreation.NAME_MAX = 20
-- Mots réservés, comparés en minuscules, mot par mot. Liste extensible : on peut ajouter des mots
-- sans toucher à la logique (CharacterCreation.validateName accepte une liste supplémentaire).
CharacterCreation.RESERVED = {
	"admin",
	"roblox",
	"moderateur",
	"modo",
	"staff",
	"systeme",
	"system",
	"support",
}
CharacterCreation.DEFAULT_NAME = "Voyageur"

-- Noms proposés par le tirage aléatoire : tous valides, pour que le tirage ne produise jamais de faute.
local NAME_POOL = { "Aldric", "Mira", "Corvin", "Lysa", "Tobin", "Elara", "Brann", "Maelo" }

-- Lettres acceptées : ASCII et lettres accentuées du français. Une liste fermée est plus sûre que les
-- classes Unicode, que les motifs Lua ne savent pas exprimer.
local ACCENTED = "àâäçéèêëîïôöùûüÿñœæÀÂÄÇÉÈÊËÎÏÔÖÙÛÜŸÑŒÆ"
local LETTERS: { [number]: boolean } = {}
for code = 65, 90 do
	LETTERS[code] = true
end
for code = 97, 122 do
	LETTERS[code] = true
end
for _, code in utf8.codes(ACCENTED) do
	LETTERS[code] = true
end

local DIGIT_MIN, DIGIT_MAX = 48, 57
local SPACE, HYPHEN, APOSTROPHE = 32, 45, 39
local CURLY_APOSTROPHE = "\u{2019}"

local MESSAGES: { [string]: string } = {
	name_length = `Le nom doit compter entre {CharacterCreation.NAME_MIN} et {CharacterCreation.NAME_MAX} caractères.`,
	name_chars = "Le nom ne peut contenir que des lettres, des chiffres, des espaces, des tirets et des apostrophes.",
	name_double_space = "Le nom ne peut pas contenir deux espaces de suite.",
	name_separator = "Le nom ne peut pas enchaîner deux séparateurs (espace, tiret, apostrophe).",
	name_edge = "Le nom doit commencer et finir par une lettre.",
	name_reserved = "Ce nom est réservé.",
	class_unknown = "Cette classe n'existe pas.",
	class_not_startable = "Cette classe ne peut pas être choisie à la création : elle s'obtient en jeu.",
	look_material = "Cette matière de tenue n'existe pas.",
	look_theme = "Ce thème de tenue n'existe pas.",
	invalid = "Les choix de création sont mal formés.",
}

local classes = Classes.new(ClassData, ProgressionData.stats.affinity)

-- Classes qu'on peut choisir au départ : les communes. Les rares, épiques et légendaires se tirent
-- (voir Classes.rollClass) ; les laisser au choix contournerait leurs taux.
local STARTABLE: { string } = {}
for _, def in classes.list() do
	if def.rarity == "commune" then
		table.insert(STARTABLE, def.id)
	end
end

local THEME_IDS: { string } = {}
for _, theme in ArmorData.themes do
	table.insert(THEME_IDS, theme.id)
end

local function problem(field: string, code: string): Problem
	return { field = field, code = code, message = MESSAGES[code] or code }
end

-- Espaces de début et de fin retirés ; apostrophe typographique ramenée à l'apostrophe droite.
function CharacterCreation.normalizeName(raw: any): string
	if type(raw) ~= "string" then
		return ""
	end
	local text = (string.gsub(raw, CURLY_APOSTROPHE, "'"))
	return string.match(text, "^%s*(.-)%s*$") or ""
end

local function isLetter(code: number): boolean
	return LETTERS[code] == true
end

local function isSeparator(code: number): boolean
	return code == SPACE or code == HYPHEN or code == APOSTROPHE
end

local function isAllowed(code: number): boolean
	return isLetter(code) or isSeparator(code) or (code >= DIGIT_MIN and code <= DIGIT_MAX)
end

-- Renvoie la liste des codes d'erreur du nom (vide si le nom est valide). Le nom est normalisé d'abord.
function CharacterCreation.validateName(raw: any, extraReserved: { string }?): { string }
	local name = CharacterCreation.normalizeName(raw)
	local length = utf8.len(name)
	if length == nil then
		return { "name_chars" }
	end

	local codes: { string } = {}
	local function flag(code: string)
		if table.find(codes, code) == nil then
			table.insert(codes, code)
		end
	end

	if length < CharacterCreation.NAME_MIN or length > CharacterCreation.NAME_MAX then
		flag("name_length")
	end

	local points: { number } = {}
	for _, code in utf8.codes(name) do
		table.insert(points, code)
	end
	for _, code in points do
		if not isAllowed(code) then
			flag("name_chars")
		end
	end
	if string.find(name, "  ", 1, true) ~= nil then
		flag("name_double_space")
	end
	-- Deux séparateurs collés sont refusés, sauf deux espaces (déjà signalés par name_double_space).
	for index = 1, #points - 1 do
		local first, second = points[index], points[index + 1]
		if
			isSeparator(first)
			and isSeparator(second)
			and not (first == SPACE and second == SPACE)
		then
			flag("name_separator")
		end
	end
	if #points > 0 then
		if not isLetter(points[1]) or not isLetter(points[#points]) then
			flag("name_edge")
		end
	end

	local reserved = {}
	for _, word in CharacterCreation.RESERVED do
		table.insert(reserved, word)
	end
	local extra: { string } = extraReserved or {}
	for _, word in extra do
		table.insert(reserved, word)
	end
	local lowered = string.lower(name)
	for token in string.gmatch(lowered, "[^ '%-]+") do
		if table.find(reserved, token) ~= nil then
			flag("name_reserved")
		end
	end

	return codes
end

-- Classes qu'on peut choisir à la création (copie : l'appelant peut la modifier sans effet de bord).
function CharacterCreation.startableClasses(): { string }
	return table.clone(STARTABLE)
end

-- Vérifie un choix complet. Renvoie (ok, erreurs) ; chaque erreur porte le champ, son code et un texte FR.
function CharacterCreation.validate(choices: any): (boolean, { Problem })
	if type(choices) ~= "table" then
		return false, { problem("choices", "invalid") }
	end
	local errors: { Problem } = {}
	for _, code in CharacterCreation.validateName(choices.name, nil) do
		table.insert(errors, problem("name", code))
	end

	local def = if type(choices.classId) == "string" then classes.get(choices.classId) else nil
	if def == nil then
		table.insert(errors, problem("classId", "class_unknown"))
	elseif def.rarity ~= "commune" then
		table.insert(errors, problem("classId", "class_not_startable"))
	end

	local look = choices.look
	if type(look) ~= "table" or table.find(ArmorData.materials, look.material) == nil then
		table.insert(errors, problem("look.material", "look_material"))
	end
	if type(look) ~= "table" or table.find(THEME_IDS, look.theme) == nil then
		table.insert(errors, problem("look.theme", "look_theme"))
	end

	return #errors == 0, errors
end

-- Générateur de Park-Miller : états dans [1, 2^31 - 2], multiplication exacte en flottant 64 bits.
local MODULUS = 2147483647
local MULTIPLIER = 48271

local function streamFrom(seed: any): (number) -> number
	local state = 1
	if type(seed) == "number" and seed == seed and math.abs(seed) < math.huge then
		state = math.floor(math.abs(seed)) % MODULUS
		if state == 0 then
			state = 1
		end
	end
	-- Renvoie un entier dans [1, count].
	return function(count: number): number
		state = (state * MULTIPLIER) % MODULUS
		return math.floor(state / MODULUS * count) + 1
	end
end

local function drawLook(draw: (number) -> number): Look
	local material = ArmorData.materials[draw(#ArmorData.materials)]
	local theme = THEME_IDS[draw(#THEME_IDS)]
	return { material = material, theme = theme }
end

-- Personnage de départ déterministe pour une graine : nom par défaut, classe et tenue tirées.
function CharacterCreation.defaults(seed: any): Choices
	local draw = streamFrom(seed)
	local classId = STARTABLE[draw(#STARTABLE)]
	return {
		name = CharacterCreation.DEFAULT_NAME,
		classId = classId,
		look = drawLook(draw),
	}
end

-- Personnage aléatoire déterministe pour une graine : nom, classe et tenue tirés dans les listes valides.
function CharacterCreation.randomize(seed: any): Choices
	local draw = streamFrom(seed)
	local name = NAME_POOL[draw(#NAME_POOL)]
	local classId = STARTABLE[draw(#STARTABLE)]
	return {
		name = name,
		classId = classId,
		look = drawLook(draw),
	}
end

-- Texte en français, prêt à afficher, de ce que le joueur a choisi.
function CharacterCreation.summary(choices: any): string
	if type(choices) ~= "table" then
		return MESSAGES.invalid
	end
	local lines: { string } = {}
	table.insert(lines, `Nom : {CharacterCreation.normalizeName(choices.name)}`)

	local def = if type(choices.classId) == "string" then classes.get(choices.classId) else nil
	if def == nil then
		table.insert(lines, "Classe : inconnue")
	else
		local key = `class_{def.id}`
		local className = if Strings.has(key) then Strings.get(key) else def.id
		table.insert(lines, `Classe : {className}`)
		local parts: { string } = {}
		for _, stat in def.stats do
			local bonus = math.floor(classes.statBonus(def.id, stat) * 100 + 0.5)
			local statName = Strings.get(`stat_{stat}`)
			table.insert(parts, `{statName} (+{bonus} %)`)
		end
		table.insert(lines, `Stats favorisées : {table.concat(parts, ", ")}`)
		table.insert(
			lines,
			`Points de départ : {ProgressionData.stats.startingPointsPerStat} dans chaque stat`
		)
	end

	local look = choices.look
	if
		type(look) == "table"
		and type(look.material) == "string"
		and type(look.theme) == "string"
	then
		local setId = `{look.material}_{look.theme}`
		local pieceId = ArmorData.sets[setId] and ArmorData.sets[setId].casque
		local setName = if pieceId then ArmorData.byId[pieceId].setName else setId
		table.insert(lines, `Tenue : {setName}`)
	else
		table.insert(lines, "Tenue : inconnue")
	end
	return table.concat(lines, "\n")
end

return CharacterCreation
