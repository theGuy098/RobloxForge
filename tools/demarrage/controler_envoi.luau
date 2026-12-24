--!nocheck
-- Contrôle des lots avant l'envoi : chaque module se compile, et les tables allégées ou découpées par
-- envoyer_code.py rendent exactement les mêmes données que le fichier d'origine. Écrit aussi le fichier .rbxm.
-- Usage : lune run tools/demarrage/controler_envoi balade [fichiers transformés...]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local serde = require("@lune/serde")

local profil = process.args[1]
local dossier = ".claude/envoi/" .. profil .. "/"
local manifeste = serde.decode("json", fs.readFile(dossier .. "manifeste.json"))
local source, classe = {}, {}
for lot = 1, manifeste.lots do
	for _, m in serde.decode("json", fs.readFile(dossier .. string.format("lot_%02d.json", lot))) do
		assert(source[m.chemin] == nil, "deux fois dans les lots : " .. m.chemin)
		source[m.chemin], classe[m.chemin] = m.source, m.classe
		luau.compile(m.source)
	end
end
for _, m in manifeste.modules do
	assert(#source[m.chemin] == m.taille, "longueur : " .. m.chemin)
end

local function pareil(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for cle, valeur in a do
		if not pareil(valeur, b[cle]) then
			return false
		end
	end
	for cle in b do
		if a[cle] == nil then
			return false
		end
	end
	return true
end
local function charger(texte, chemin)
	local env = setmetatable({
		script = setmetatable({}, {
			__index = function(_, nom)
				return chemin .. "/" .. nom
			end,
		}),
		require = function(cible)
			return charger(source[cible], cible)
		end,
	}, { __index = getfenv() })
	return luau.load(luau.compile(texte), { debugName = chemin, environment = env })()
end
for i = 2, #process.args do
	local origine = process.args[i]
	local chemin = string.gsub(origine, "^src/shared", "ReplicatedStorage/Shared")
	chemin = string.gsub(chemin, "%.lua$", "")
	local avant, apres = charger(fs.readFile(origine), chemin), charger(source[chemin], chemin)
	assert(
		next(avant) ~= nil and pareil(avant, apres),
		"données changées par l'envoi : " .. origine
	)
	print("données identiques après découpage : " .. origine)
end

-- Secours sans HTTP : tout le code dans un seul modèle, scripts d'entrée éteints.
local racine = roblox.Instance.new("Folder")
racine.Name = "EnvoiCode_" .. profil
for _, m in manifeste.modules do
	local ici, courant = racine, ""
	for _, nom in string.split(m.chemin, "/") do
		courant = if courant == "" then nom else courant .. "/" .. nom
		local suivant = ici:FindFirstChild(nom)
		if suivant == nil then
			suivant = roblox.Instance.new(classe[courant] or "Folder")
			suivant.Name = nom
			suivant.Parent = ici
		end
		ici = suivant
	end
	ici.Source = m.taille and source[m.chemin]
	if ici.ClassName ~= "ModuleScript" then
		ici.Disabled = true
	end
end
fs.writeFile(dossier .. "code_" .. profil .. ".rbxm", roblox.serializeModel({ racine }))
print(#manifeste.modules .. " modules compilés")
