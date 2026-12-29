--!nocheck
-- Inscrit les monstres du bestiaire après l'envoi des GLB, sans écrire de code.
--   lune run tools/lune/inscrire_bestiaire [numeros.json] [--prets id1,id2] [--sortie dossier]
-- numeros.json (par défaut art/export/bestiaire/assets_ids.json) : { "lynx_mousseux": "123456", ... }, les numéros
-- déjà inscrits sont gardés. --prets : modèles vus et acceptés dans Studio (les anciennes espèces reviennent).
-- Écrit bestiaire_assets.lua, recopie rigs et couleurs d'Atelier en morceaux, met à jour `prets`.

local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")

local STUDIO = "art/export/bestiaire/studio"
local TAILLE_MAX = 180000 -- un script Roblox s'arrête à 200 000 caractères

local numeros = "art/export/bestiaire/assets_ids.json"
local sortie = "src/shared/data/monstres"
local prets = {}
local i = 1
while i <= #process.args do
	local arg = process.args[i]
	if arg == "--prets" then
		for id in string.gmatch(process.args[i + 1], "[%w_]+") do
			table.insert(prets, id)
		end
		i += 1
	elseif arg == "--sortie" then
		sortie = process.args[i + 1]
		i += 1
	else
		numeros = arg
	end
	i += 1
end

local function lireModule(chemin)
	return luau.load(fs.readFile(chemin), { debugName = chemin })()
end

local rigs = lireModule(`{STUDIO}/rigs_bestiaire.lua`)

local assets = {}
if fs.isFile(`{sortie}/bestiaire_assets.lua`) then
	for id, numero in
		string.gmatch(fs.readFile(`{sortie}/bestiaire_assets.lua`), "\n\t([%w_]+) = (%d+),")
	do
		assets[id] = numero
	end
end
assert(fs.isFile(numeros), `fichier des numéros introuvable : {numeros}`)
for id, numero in serde.decode("json", fs.readFile(numeros)) do
	local texte = if type(numero) == "number" then string.format("%.0f", numero) else numero
	assert(rigs[id] ~= nil, `« {id} » n'est pas un monstre du bestiaire`)
	assert(string.match(texte, "^[1-9]%d*$"), `« {id} » : numéro illisible`)
	assets[id] = texte
end

local function tries(t)
	local ids = {}
	for id in t do
		table.insert(ids, id)
	end
	table.sort(ids)
	return ids
end

local lignes = {
	"--!strict",
	"-- Généré par `lune run tools/lune/inscrire_bestiaire` : ne pas modifier à la main.",
	"-- Numéros d'asset des GLB du bestiaire d'Atelier envoyés à Roblox (modèle -> numéro). Vide tant que rien n'est envoyé.",
	"",
	"local Assets: { [string]: number } = {",
}
for _, id in tries(assets) do
	table.insert(lignes, `\t{id} = {assets[id]},`)
end
table.insert(lignes, "}\n\nreturn Assets\n")
fs.writeFile(`{sortie}/bestiaire_assets.lua`, table.concat(lignes, "\n"))

-- Recopie un fichier « return { id = ..., } » en morceaux, coupés entre deux monstres.
local function decouper(source, prefixe)
	local entrees = {}
	local courante = nil
	for ligne in string.gmatch(fs.readFile(source), "[^\n]*\n") do
		if string.match(ligne, "^\t[%w_]+ = ") or string.match(ligne, '^\t%["[%w_]+"%] = ') then
			courante = { ligne }
			table.insert(entrees, courante)
		elseif courante and not string.match(ligne, "^}") then
			table.insert(courante, ligne)
		end
	end
	local morceaux, morceau, taille = {}, {}, 0
	for _, entree in entrees do
		local texte = table.concat(entree)
		if taille + #texte > TAILLE_MAX then
			table.insert(morceaux, table.concat(morceau))
			morceau, taille = {}, 0
		end
		table.insert(morceau, texte)
		taille += #texte
	end
	table.insert(morceaux, table.concat(morceau))
	for n, texte in morceaux do
		fs.writeFile(
			`{sortie}/{prefixe}_{n}.lua`,
			`--!nocheck\n-- Copie d'Atelier (tools/lune/inscrire_bestiaire) : ne pas modifier à la main.\nreturn \{\n{texte}}\n`
		)
	end
	return #entrees
end

decouper(`{STUDIO}/rigs_bestiaire.lua`, "bestiaire_rigs")
decouper(`{STUDIO}/couleurs_bestiaire.lua`, "bestiaire_couleurs")

if #prets > 0 then
	local chemin = `{sortie}/remplacements.lua`
	if not fs.isFile(chemin) then
		chemin = "src/shared/data/monstres/remplacements.lua"
	end
	local table_ = lireModule(chemin)
	for _, id in prets do
		assert(assets[id] ~= nil, `« {id} » n'a pas encore de numéro : pas prêt`)
		table_.prets[id] = true
	end
	local bloc = { "prets = {" }
	for _, id in tries(table_.prets) do
		table.insert(bloc, `\t\t\t{id} = true,`)
	end
	table.insert(bloc, "\t\t},")
	local texte, n = string.gsub(fs.readFile(chemin), "prets = %b{},", (table.concat(bloc, "\n")))
	assert(n == 1, "table `prets` introuvable dans remplacements.lua")
	fs.writeFile(`{sortie}/remplacements.lua`, texte)
end

print(`{#tries(assets)} numéros inscrits, {#prets} modèles déclarés prêts, dans {sortie}`)
