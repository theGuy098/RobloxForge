--!nocheck
-- Quels modules de src/ partent dans la place pour un profil de démarrage ? Le manifeste part des deux init, garde les
-- blocs que le profil allume, puis suit tous les `require`. Rien d'autre n'est envoyé : ni l'ancien monde, ni la suite
-- de l'histoire. Lu par tests/DemarrageEssai.spec.lua et par tools/studio/envoyer_code.py.
-- Liste en JSON : lune run tools/demarrage/lister balade
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Manifeste = {}

Manifeste.SERVEUR = "src/server/init.server.lua"
Manifeste.CLIENT = "src/client/init.client.lua"
local TEXTES = "src/shared/data/StringsExtra.lua"

local sources
local function lire()
	if sources ~= nil then
		return sources
	end
	sources = {}
	local function parcourir(dossier)
		for _, nom in fs.readDir(dossier) do
			local chemin = dossier .. "/" .. nom
			if fs.isDir(chemin) then
				parcourir(chemin)
			elseif string.sub(nom, -4) == ".lua" then
				sources[chemin] = fs.readFile(chemin)
			end
		end
	end
	parcourir("src")
	return sources
end
Manifeste.sources = lire

-- Chemin « a/b/../c » ramené à « a/c ».
local function normaliser(chemin)
	local morceaux = {}
	for _, morceau in string.split(chemin, "/") do
		if morceau == ".." then
			table.remove(morceaux)
		elseif morceau ~= "." and morceau ~= "" then
			table.insert(morceaux, morceau)
		end
	end
	return table.concat(morceaux, "/")
end

local function fichier(chemin)
	local tous = lire()
	for _, essai in { chemin .. ".lua", chemin .. "/init.lua" } do
		if tous[essai] then
			return essai
		end
	end
	return nil
end

-- Retire les commentaires (blocs et fins de ligne) ; un « -- » dans une chaîne est rare et sans effet ici.
local function sansCommentaires(texte)
	texte = string.gsub(texte, "%-%-%[(=*)%[.-%]%1%]", "")
	return (string.gsub(texte, "%-%-[^\n]*", ""))
end

local function parent(chemin)
	return string.match(chemin, "^(.*)/[^/]*$") or ""
end

-- Expression « script.Parent.logic.X » -> « src/shared/logic/X », avec les alias locaux déjà vus.
local function evaluer(expression, moi, alias)
	local e = string.gsub(expression, "%s+", "")
	e = string.gsub(e, "::[%w_]+", "")
	e = string.gsub(e, 'game:GetService%("([%w_]+)"%)', "%1")
	e = string.gsub(e, ':WaitForChild%("([%w_]+)"[^)]*%)', ".%1")
	e = string.gsub(e, ':FindFirstChild%("([%w_]+)"[^)]*%)', ".%1")
	e = string.gsub(e, "[()]", "")
	local morceaux = string.split(e, ".")
	local tete, ici = morceaux[1], nil
	if tete == "script" then
		ici = moi
	elseif tete == "ReplicatedStorage" then
		ici = "RS"
	else
		ici = alias[tete]
	end
	if ici == nil then
		return nil
	end
	for i = 2, #morceaux do
		local m = morceaux[i]
		if m == "Parent" then
			ici = parent(ici)
		elseif ici == "RS" and m == "Shared" then
			ici = "src/shared"
		elseif string.match(m, "^[%w_]+$") then
			ici ..= "/" .. m
		else
			return nil
		end
	end
	return ici
end

local memoire = {}
-- Modules demandés par un texte : { [chemin] = true }, et les expressions qui n'ont pas pu être suivies.
function Manifeste.demandes(chemin, texte)
	local cle = if texte == nil then chemin else nil
	if cle and memoire[cle] then
		return memoire[cle].vus, memoire[cle].inconnus
	end
	local s = sansCommentaires(texte or lire()[chemin])
	local estInit = string.find(chemin, "/init%.") ~= nil
	local dossier = parent(chemin)
	local moi = if estInit then dossier else string.gsub(chemin, "%.lua$", "")
	-- `require("./x")` part du dossier du fichier ; pour un init, du dossier qui contient son dossier.
	local base = if estInit then parent(dossier) else dossier
	local vus, inconnus, alias = {}, {}, {}
	for nom, valeur in string.gmatch(s, "local%s+([%w_]+)[^=\n]*=%s*([^\n]+)") do
		if not string.find(valeur, "require", 1, true) then
			alias[nom] = evaluer(valeur, moi, alias)
		end
	end
	local function voir(cible, expression)
		local trouve = cible and fichier(cible)
		if trouve then
			vus[trouve] = true
		else
			table.insert(inconnus, expression)
		end
	end
	local depart = 1
	while true do
		local debut, fin = string.find(s, "%f[%w_]require%f[^%w_]", depart)
		if debut == nil then
			break
		end
		depart = fin + 1
		local suite = string.match(string.sub(s, fin + 1), "^%s*::%s*any%s*%)%s*(%b())")
			or string.match(string.sub(s, fin + 1), "^%s*(%b())")
		if suite then
			local dedans = string.sub(suite, 2, -2)
			local relatif = string.match(dedans, '"(%.%.?/[%w_/%.]*[%w_])"')
			local propre = string.match(dedans, '"@self/([%w_/]+)"')
			if relatif then
				voir(normaliser(base .. "/" .. relatif), dedans)
			elseif propre then
				voir(dossier .. "/" .. propre, dedans)
			elseif not string.find(dedans, "[%[%]]") and not string.find(dedans, "%.%.%s") then
				voir(evaluer(dedans, moi, alias), dedans)
			end
		end
	end
	-- Chargeurs par nom : load("data", "X") (deux dossiers au-dessus) et load("X") (module voisin).
	-- La même chose en WaitForChild (donjons) : shared("logic", "X"), et sibling("X") pour src/shared/logic.
	local parGroupe = string.find(s, ":WaitForChild%(group%)%s*:WaitForChild%(name%)") ~= nil
	if string.find(s, ':WaitForChild%("logic"%)%s*:WaitForChild%(name%)') then
		for nom in string.gmatch(s, 'sibling%(%s*"([%w_]+)"%s*%)') do
			local trouve = fichier("src/shared/logic/" .. nom)
			if trouve then
				vus[trouve] = true
			end
		end
	end
	if parGroupe or string.find(s, "Parent.Parent[group][name]", 1, true) then
		for groupe, nom in string.gmatch(s, '%(%s*"(%w+)"%s*,%s*"([%w_]+)"%s*%)') do
			local trouve = fichier("src/shared/" .. groupe .. "/" .. nom)
			if trouve then
				vus[trouve] = true
			end
		end
	end
	if string.find(s, "Parent[name]", 1, true) then
		for nom in string.gmatch(s, 'load%w*%(%s*"([%w_]+)"%s*%)') do
			local trouve = fichier(dossier .. "/" .. nom)
			if trouve then
				vus[trouve] = true
			end
		end
	end
	if cle then
		memoire[cle] = { vus = vus, inconnus = inconnus }
	end
	return vus, inconnus
end

-- Découpe un init : `libre` (hors des blocs) et les blocs { genre, drapeau, nom, texte }. Un bloc va de
-- `service("X", function()` à la ligne `end)` de même retrait.
function Manifeste.blocs(texte)
	local libre, blocs, ouvert = {}, {}, nil
	for ligne in string.gmatch(texte .. "\n", "(.-)\n") do
		if ouvert then
			table.insert(ouvert.lignes, ligne)
			if ligne == ouvert.retrait .. "end)" then
				ouvert.texte = table.concat(ouvert.lignes, "\n")
				table.insert(blocs, ouvert)
				ouvert = nil
			end
		else
			local retrait, genre, a, b =
				string.match(ligne, '^(%s*)(start%u%l+)%("([%w_]+)",%s*"([%w_]+)"')
			if genre == nil then
				retrait, genre, b = string.match(ligne, '^(%s*)(service)%("([%w_]+)"')
				if genre == nil then
					retrait, genre, b = string.match(ligne, '^(%s*)(controller)%("([%w_]+)"')
				end
			end
			if genre then
				ouvert =
					{ retrait = retrait, genre = genre, drapeau = a, nom = b, lignes = { ligne } }
			else
				table.insert(libre, ligne)
			end
		end
	end
	assert(
		ouvert == nil,
		"bloc jamais fermé dans un init : " .. (if ouvert then ouvert.nom else "")
	)
	return table.concat(libre, "\n"), blocs
end

local function ensemble(liste)
	local s = {}
	for _, nom in liste do
		s[nom] = true
	end
	return s
end

-- Retire de l'init les blocs « if profile.menu … end » et « if profile.oldWorld … end » que le profil éteint. Ils
-- commencent et finissent au même retrait.
local function sansOption(texte, condition, garde)
	if garde then
		return texte
	end
	local sortie, retrait = {}, nil
	for ligne in string.gmatch(texte .. "\n", "(.-)\n") do
		if retrait then
			if ligne == retrait .. "end" or ligne == retrait .. "else" then
				retrait = nil
			end
		else
			local r = string.match(ligne, "^(%s*)if " .. condition .. " then$")
			if r then
				retrait = r
			else
				table.insert(sortie, ligne)
			end
		end
	end
	return table.concat(sortie, "\n")
end

-- Tous les modules d'un profil, triés, et les expressions `require` impossibles à suivre.
function Manifeste.profil(nom)
	local config = require("../../src/shared/data/ServerConfig")
	local profil = config.profiles[nom] or error("profil inconnu : " .. tostring(nom))
	local drapeaux = ensemble(profil.features)
	local services, controleurs = ensemble(profil.services), ensemble(profil.controllers)
	local vus, aVoir, inconnus = {}, {}, {}
	local function ajouter(liste)
		for chemin in liste do
			if not vus[chemin] then
				vus[chemin] = true
				table.insert(aVoir, chemin)
			end
		end
	end
	for _, entree in { Manifeste.SERVEUR, Manifeste.CLIENT } do
		vus[entree] = true
		local texte = lire()[entree]
		texte = sansOption(texte, "profile.oldWorld", profil.oldWorld)
		texte = sansOption(texte, "wanted.ProgressionService", services.ProgressionService)
		texte = sansOption(texte, "profile.menu", profil.menu)
		if not profil.menu then
			-- showMenu n'est appelée que par le bloc retiré ci-dessus.
			local a = string.find(texte, "local function showMenu", 1, true)
			local b = a and string.find(texte, "\nend\n", a, true)
			if a and b then
				texte = string.sub(texte, 1, a - 1) .. string.sub(texte, b + 5)
			end
		end
		local libre, blocs = Manifeste.blocs(texte)
		local function lireBloc(morceau)
			local demandes, rates = Manifeste.demandes(entree, morceau)
			ajouter(demandes)
			for _, r in rates do
				table.insert(inconnus, entree .. " : " .. r)
			end
		end
		-- Les alias (Shared...) sont dans la partie libre : elle précède chaque bloc.
		lireBloc(libre)
		for _, bloc in blocs do
			local garde = if bloc.genre == "service"
				then services[bloc.nom]
				elseif bloc.genre == "controller" then controleurs[bloc.nom]
				else drapeaux[bloc.drapeau]
			if garde then
				lireBloc(libre .. "\n" .. bloc.texte)
			end
		end
	end
	while #aVoir > 0 do
		local chemin = table.remove(aVoir)
		local demandes, rates = Manifeste.demandes(chemin)
		ajouter(demandes)
		for _, r in rates do
			table.insert(inconnus, chemin .. " : " .. r)
		end
		if chemin == TEXTES then
			for pack, drapeau in string.gmatch(lire()[TEXTES], 'optional%("(%w+)", "(%w+)"%)') do
				if drapeaux[drapeau] then
					ajouter({ ["src/shared/data/textes/" .. pack .. ".lua"] = true })
				end
			end
		end
	end
	local liste = {}
	for chemin in vus do
		table.insert(liste, chemin)
	end
	table.sort(liste)
	table.sort(inconnus)
	return liste, inconnus
end

return Manifeste
