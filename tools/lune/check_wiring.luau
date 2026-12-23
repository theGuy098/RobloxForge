--!nocheck
-- Vérification statique du câblage des points d'entrée (src/server/init.server.lua, src/client/init.client.lua).
-- Personne ne lance ces deux fichiers hors de Roblox : une faute de chemin dans un require, un remote déclaré
-- sans builder, un drapeau absent de ServerConfig ou un service sans `start` ne se verrait qu'en Studio.
-- Ce module les détecte sous Lune, par lecture des fichiers du dépôt.
--
-- Usage (depuis la racine du dépôt) : lune run tools/lune/check_wiring --rapport
-- Code de sortie 1 si au moins une anomalie. Sans `--rapport`, le module ne fait que se charger : c'est le cas
-- quand tests/WiringStatic.spec.lua le réutilise.
--
-- Règles (la lettre sert de préfixe dans le rapport) :
--   a. chaque require(script.X.Y) des points d'entrée pointe vers un src/<côté>/X/Y.lua existant ;
--   b. chaque require("./remotes/Y") de RemoteDefinitionsExtra correspond à data/remotes/Y.lua, et réciproquement ;
--   c. chaque drapeau utilisé (startFeature, startOptional, ServerConfig.features.X) existe dans ServerConfig ;
--   d. chaque service ou contrôleur démarré expose `function X.start` ;
--   e. aucun fichier de src/ n'est vide ni ne contient une chaîne ressemblant à une clé ou un secret.

local fs = require("@lune/fs")
local process = require("@lune/process")

local Wiring = {}

Wiring.SERVER_ENTRY = "src/server/init.server.lua"
Wiring.CLIENT_ENTRY = "src/client/init.client.lua"
Wiring.SERVER_CONFIG = "src/shared/data/ServerConfig.lua"
Wiring.REMOTES_EXTRA = "src/shared/data/RemoteDefinitionsExtra.lua"
Wiring.REMOTES_DIR = "src/shared/data/remotes"

-- Une clé ou un jeton collé fait au moins 40 caractères alphanumériques (ou + / =) et mêle chiffres, majuscules
-- et minuscules. Les identifiants Lua courts et les noms de classes ne l'atteignent pas.
local SECRET_MIN_LENGTH = 40

-- Liste blanche : les alphabets base64 écrits en clair dans le code (encodeurs, tests de base64) ne sont pas des
-- secrets. Un jeton qui contient l'un de ces marqueurs est ignoré.
local ALPHABET_MARKERS = {
	"ABCDEFGHIJKLMNOPQRSTUVWXYZ",
	"abcdefghijklmnopqrstuvwxyz",
	"0123456789",
}

-- Parcourt un texte ligne à ligne, numéros de ligne à partir de 1. Ajoute un saut de ligne final pour que la
-- dernière ligne soit aussi vue.
local function eachLine(text: string, callback: (number, string) -> ())
	local lineNo = 0
	for line in string.gmatch(text .. "\n", "(.-)\n") do
		lineNo = lineNo + 1
		callback(lineNo, line)
	end
end

-- Liste récursivement les fichiers .lua d'un dossier, chemins relatifs à la racine, triés.
local function listLua(dir: string, found: { string }?): { string }
	local out = found or {}
	for _, entry in fs.readDir(dir) do
		local full = dir .. "/" .. entry
		if fs.isDir(full) then
			listLua(full, out)
		elseif string.sub(entry, -4) == ".lua" then
			table.insert(out, full)
		end
	end
	if found == nil then
		table.sort(out)
	end
	return out
end
Wiring.listLua = listLua

-- ---------------------------------------------------------------------------------------------------------------
-- Analyse de texte (pure : aucune lecture disque, testée par tests/WiringStatic.spec.lua)
-- ---------------------------------------------------------------------------------------------------------------

-- Chemin source attendu pour `require(script.a.b)` dans le point d'entrée d'un côté (« server » ou « client »).
function Wiring.sourcePathOf(side: string, path: string): string
	local relative = (string.gsub(path, "%.", "/"))
	return "src/" .. side .. "/" .. relative .. ".lua"
end

-- Tous les `require(script.a.b)` d'un texte, avec leur numéro de ligne.
function Wiring.scriptRequires(text: string)
	local found = {}
	eachLine(text, function(lineNo, line)
		for path in string.gmatch(line, "require%(script%.([%w_%.]+)%)") do
			table.insert(found, { line = lineNo, path = path })
		end
	end)
	return found
end

-- Messages pour les require(script...) dont la cible n'existe pas. `exists` teste un chemin relatif.
function Wiring.missingScriptRequires(
	entry: string,
	side: string,
	text: string,
	exists: (string) -> boolean
)
	local messages = {}
	for _, req in Wiring.scriptRequires(text) do
		local target = Wiring.sourcePathOf(side, req.path)
		if not exists(target) then
			table.insert(
				messages,
				string.format(
					"%s:%d require(script.%s) : %s absent",
					entry,
					req.line,
					req.path,
					target
				)
			)
		end
	end
	return messages
end

-- Noms des builders listés dans RemoteDefinitionsExtra : require("./remotes/Nom").
function Wiring.remoteBuilders(text: string)
	local found = {}
	eachLine(text, function(lineNo, line)
		local name = string.match(line, 'require%("%./remotes/([%w_]+)"%)')
		if name ~= nil then
			table.insert(found, { line = lineNo, name = name })
		end
	end)
	return found
end

-- Croise les builders déclarés avec les fichiers présents dans data/remotes/ : dans les deux sens.
function Wiring.remoteProblems(extraText: string, builderFiles: { string }): { string }
	local messages = {}
	local present = {}
	for _, file in builderFiles do
		present[file] = true
	end
	local referenced = {}
	for _, ref in Wiring.remoteBuilders(extraText) do
		referenced[ref.name] = true
		local expected = Wiring.REMOTES_DIR .. "/" .. ref.name .. ".lua"
		if not present[expected] then
			table.insert(
				messages,
				string.format(
					"%s:%d require('./remotes/%s') : %s absent",
					Wiring.REMOTES_EXTRA,
					ref.line,
					ref.name,
					expected
				)
			)
		end
	end
	for _, file in builderFiles do
		local base = string.match(file, "([^/]+)%.lua$")
		if base ~= nil and not referenced[base] then
			table.insert(
				messages,
				file
					.. " : builder jamais référencé dans RemoteDefinitionsExtra (remote jamais déclaré)"
			)
		end
	end
	return messages
end

-- Clés de ServerConfig.features : lignes « clé = valeur » entre `features = {` et la fermeture `},`.
function Wiring.featureKeys(text: string)
	local keys = {}
	local inside = false
	for line in string.gmatch(text .. "\n", "(.-)\n") do
		if not inside then
			if string.find(line, "features = {", 1, true) ~= nil then
				inside = true
			end
		else
			if string.match(line, "^%s*},") ~= nil then
				break
			end
			local key = string.match(line, "^%s*([%a_][%w_]*)%s*=")
			if key ~= nil then
				keys[key] = true
			end
		end
	end
	return keys
end

-- Drapeaux utilisés : startFeature("flag", "Nom", ...), startOptional("flag", "Nom", ...), et lectures directes
-- ServerConfig.features.flag ou features.flag. Pour les deux premiers, `name` est le module démarré.
function Wiring.flagUses(text: string)
	local uses = {}
	eachLine(text, function(lineNo, line)
		for kind, flag, name in string.gmatch(line, '(start%a+)%("([%w_]+)",%s*"([%w_]+)"') do
			if kind == "startFeature" or kind == "startOptional" then
				table.insert(uses, { line = lineNo, flag = flag, name = name, kind = kind })
			end
		end
		for flag in string.gmatch(line, "features%.([%w_]+)") do
			table.insert(uses, { line = lineNo, flag = flag, name = nil, kind = "direct" })
		end
	end)
	return uses
end

-- Messages pour les drapeaux absents de ServerConfig.features.
function Wiring.flagProblems(entry: string, uses: { any }, keys: { [string]: boolean }): { string }
	local messages = {}
	for _, use in uses do
		if not keys[use.flag] then
			table.insert(
				messages,
				string.format(
					"%s:%d drapeau « %s » (%s) absent de ServerConfig.features",
					entry,
					use.line,
					use.flag,
					use.kind
				)
			)
		end
	end
	return messages
end

-- Noms de modules dont le point d'entrée appelle `X.start(`, `X.start)` ou `X.start,` (hors `loader().start()`).
function Wiring.startedModules(text: string): { [string]: boolean }
	local names = {}
	for name in string.gmatch(text, "([%w_]+)%.start[%(%),]") do
		names[name] = true
	end
	return names
end

-- Vrai si le module définit `function Nom.start` (le frontière évite de confondre Nom avec NomAutre).
function Wiring.definesStart(sourceText: string, name: string): boolean
	return string.find(sourceText, "function " .. name .. "%.start%f[^%w_]") ~= nil
end

local function isAlphabetLiteral(token: string): boolean
	for _, marker in ALPHABET_MARKERS do
		if string.find(token, marker, 1, true) ~= nil then
			return true
		end
	end
	return false
end

-- Jetons ressemblant à une clé collée : { line, length } pour chaque occurrence suspecte.
function Wiring.secretLikeTokens(text: string)
	local hits = {}
	eachLine(text, function(lineNo, line)
		for token in string.gmatch(line, "[%w%+/=]+") do
			local looksLikeKey = #token >= SECRET_MIN_LENGTH
				and string.find(token, "%d") ~= nil
				and string.find(token, "%u") ~= nil
				and string.find(token, "%l") ~= nil
			if looksLikeKey and not isAlphabetLiteral(token) then
				table.insert(hits, { line = lineNo, length = #token })
			end
		end
	end)
	return hits
end

-- Grille de la carte (hauteurs, biomes) : du texte codé par l'outil, en une seule longue chaîne. Exception étroite :
-- ce dossier, cet en-tête, un seul `return "..."` de plus de 50 000 caractères. Tout autre fichier reste contrôlé.
function Wiring.isGeneratedGrid(file: string, text: string): boolean
	return string.find(file, "^src/shared/data/carte/%u%l+%d*%.lua$") ~= nil
		and string.find(text, "GÉNÉRÉ par tools/carte/exporter_grille.py", 1, true) ~= nil
		and string.find(text, '^[^\n]*\n[^\n]*\nreturn "[^\n]+"%s*$') ~= nil
		and #text > 50000
end

-- Vrai si le fichier ne contient que des espaces : un module vide ne fait rien et masque souvent une erreur
-- d'écriture.
function Wiring.isBlank(text: string): boolean
	return string.match(text, "^%s*$") ~= nil
end

-- ---------------------------------------------------------------------------------------------------------------
-- Analyse du dépôt (lit le disque depuis la racine)
-- ---------------------------------------------------------------------------------------------------------------

-- Lance toutes les règles. Renvoie { problems = { { rule, message } }, counts = { ... } }.
function Wiring.audit()
	local problems = {}
	local counts = { requires = 0, remotes = 0, flags = 0, starts = 0, files = 0 }
	local function add(rule: string, messages: { string })
		for _, message in messages do
			table.insert(problems, { rule = rule, message = message })
		end
	end

	local sources = listLua("src")
	local present = {}
	for _, file in sources do
		present[file] = true
	end
	local function exists(path: string): boolean
		return present[path] == true
	end

	local entries = {
		{ entry = Wiring.SERVER_ENTRY, side = "server" },
		{ entry = Wiring.CLIENT_ENTRY, side = "client" },
	}
	local features = Wiring.featureKeys(fs.readFile(Wiring.SERVER_CONFIG))
	local startedNames: { [string]: boolean } = {}

	for _, e in entries do
		local text = fs.readFile(e.entry)

		counts.requires += #Wiring.scriptRequires(text)
		add("a", Wiring.missingScriptRequires(e.entry, e.side, text, exists))

		local uses = Wiring.flagUses(text)
		counts.flags += #uses
		add("c", Wiring.flagProblems(e.entry, uses, features))

		for name in pairs(Wiring.startedModules(text)) do
			startedNames[name] = true
		end
		for _, use in uses do
			if use.name ~= nil then
				startedNames[use.name] = true
			end
		end
	end

	local extraText = fs.readFile(Wiring.REMOTES_EXTRA)
	counts.remotes = #Wiring.remoteBuilders(extraText)
	add("b", Wiring.remoteProblems(extraText, listLua(Wiring.REMOTES_DIR)))

	-- Chaque module démarré doit être défini par un fichier unique de server/ ou client/, avec sa fonction start.
	local owners: { [string]: { string } } = {}
	for _, file in sources do
		local base = string.match(file, "([^/]+)%.lua$")
		if
			base ~= nil
			and (
				string.find(file, "^src/server/") ~= nil
				or string.find(file, "^src/client/") ~= nil
			)
		then
			owners[base] = owners[base] or {}
			table.insert(owners[base], file)
		end
	end
	local orderedNames = {}
	for name in pairs(startedNames) do
		table.insert(orderedNames, name)
	end
	table.sort(orderedNames)
	for _, name in orderedNames do
		counts.starts += 1
		local candidates = owners[name] or {}
		if #candidates ~= 1 then
			add("d", {
				string.format(
					"%s : %d fichier(s) trouvé(s) dans server/ ou client/ (attendu : 1)",
					name,
					#candidates
				),
			})
		elseif not Wiring.definesStart(fs.readFile(candidates[1]), name) then
			add(
				"d",
				{
					string.format(
						"%s : %s ne définit pas « function %s.start »",
						name,
						candidates[1],
						name
					),
				}
			)
		end
	end

	for _, file in sources do
		counts.files += 1
		local text = fs.readFile(file)
		if Wiring.isBlank(text) then
			add("e", { file .. " : fichier vide" })
		end
		for _, hit in if Wiring.isGeneratedGrid(file, text) then {} else Wiring.secretLikeTokens(text) do
			add("e", {
				string.format(
					"%s:%d : jeton de %d caractères ressemblant à une clé ou un secret",
					file,
					hit.line,
					hit.length
				),
			})
		end
	end

	return { problems = problems, counts = counts }
end

if table.find(process.args, "--rapport") ~= nil then
	local report = Wiring.audit()
	local c = report.counts
	print(
		string.format(
			"Contrôles : %d require(script), %d remotes, %d drapeaux, %d démarrages, %d fichiers src",
			c.requires,
			c.remotes,
			c.flags,
			c.starts,
			c.files
		)
	)
	for _, problem in report.problems do
		print(string.format("[%s] %s", problem.rule, problem.message))
	end
	if #report.problems == 0 then
		print("Aucune anomalie de câblage.")
	end
	process.exit(if #report.problems == 0 then 0 else 1)
end

return Wiring
