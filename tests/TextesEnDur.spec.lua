--!nocheck
-- Étape 1.10 : aucun texte visible en dur dans src/client ni src/server. Le contrôle relit les sources (Lune
-- seulement ; dans Studio il passe). Une chaîne est signalée si elle n'est pas dans un journal et si :
--   * elle contient une lettre accentuée ou deux mots de suite, ou
--   * c'est un mot courant de bouton (MOTS), ou
--   * elle est posée sur Text, PlaceholderText, ActionText, ObjectText ou envoyée à Kick.
-- Limite : un mot isolé, sans accent, absent de MOTS et passé à une fonction d'écran n'est pas vu.
-- Correction : mettre le texte dans shared/data/textes/<Domaine>.lua (fr et en) et appeler Strings.get.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Locale = Loader.load("logic", "Locale")
local Strings = Loader.load("data", "Strings")
local StringsEn = Loader.load("data", "StringsEn")
local StringsExtra = Loader.load("data", "StringsExtra")
local MarketStringsEn = Loader.load("data", "MarketStringsEn")

local RACINES = { "src/client", "src/server" }

-- EXCEPTIONS. Fichiers : données bilingues côté serveur, qui ne doivent pas aller dans shared/ (secret d'auteur
-- ou fiches lues par le seul serveur).
local FICHIERS_BILINGUES = {
	["src/server/histoire/Suite.lua"] = true,
	["src/server/factions/FactionsOmbre.lua"] = true,
	["src/server/donjons/DungeonFiches.lua"] = true,
	["src/server/amitie/AmitieData.lua"] = true,
}

-- Appels dont les chaînes vont au journal (développeur), jamais à l'écran.
local JOURNAUX = {
	warn = true,
	print = true,
	error = true,
	assert = true,
	warnOnce = true,
	safely = true,
	guarded = true,
	["AuditLog.record"] = true,
}

-- Noms d'articulations de Roblox.
local ARTICULATIONS = {
	["Right Arm"] = true,
	["Left Arm"] = true,
	["Right Hip"] = true,
	["Left Hip"] = true,
	["Right Shoulder"] = true,
	["Left Shoulder"] = true,
}

-- Chaînes précises, par fichier.
local CHAINES = {
	-- Abréviations de deux lettres dessinées dans l'icône (pictogrammes).
	["src/client/ui/ItemIcon.lua"] = { "Lé", "Ré", "Ép" },
	-- Une langue s'affiche dans sa propre langue.
	["src/client/ui/SettingsScreen.lua"] = { "Français", "English" },
	-- Motifs d'échec rendus au code serveur, puis journalisés.
	["src/server/services/CinematicService.lua"] = { "profil non chargé", "personnage absent" },
	["src/server/services/ArmorModelService.lua"] = {
		"aucune tentative",
		"réponse vide",
		"aucun Model dans l'asset",
	},
	["src/server/services/AuditLog.lua"] = { "<payload non sérialisable>" },
	-- Noms d'instances passés à une fonction, jamais affichés.
	["src/client/ui/CartePage.lua"] = { "Plus" },
	["src/server/services/GreyboxService.lua"] = { "Marchand" },
	-- Motif d'abandon de la scène, jamais affiché.
	["src/client/controllers/OuvertureController.lua"] = { "arrêt" },
}

-- DETTE : fichiers d'autres chantiers, à traiter par leur propriétaire. Le nombre ne peut que baisser ; une
-- nouvelle chaîne fait échouer le contrôle. Retirer la ligne quand le fichier est propre.
local DETTE: { [string]: number } = {
	-- Marché : libellés de la page et invite au monde.
	["src/client/ui/pages/MarketPage.lua"] = 45,
	["src/server/services/MarketService.lua"] = 3,
	-- Motifs et diagnostics (journal ou réponse au code), à confirmer par leur chantier.
	["src/server/services/MonsterModelService.lua"] = 3,
	["src/server/services/DungeonLocalHost.lua"] = 1,
	["src/server/services/PartyService.lua"] = 1,
	["src/server/services/StoryService.lua"] = 2,
	["src/server/services/TradeService.lua"] = 4,
}

local MOTS = {}
for mot in
	string.gmatch(
		"Accepter Acheter Annuler Attaque Aide Arme Casque Copier Effacer Esquive Fermer Indice Inventaire "
			.. "Jouer Marchand Musique Non Options Oui Ouvrir Passer Plus Quitter Refuser Retour Sac Suivant "
			.. "Ultime Valider Vendre",
		"%a+"
	)
do
	MOTS[mot] = true
end
-- Noms d'instances et non libellés.
local AVANT_NOM = { "Name%s*[=~]=?%s*$", "FindFirstChild%w*%($", "WaitForChild%($" }
local PUITS = { "Text", "PlaceholderText", "ActionText", "ObjectText" }

type Chaine = { ligne: number, texte: string, avant: string, appels: { string }, apres: string }

-- Découpe une source Luau : rend les chaînes littérales, sans les commentaires.
local function chaines(source: string): { Chaine }
	local resultat = {}
	local code, pile = "", {}
	local i, ligne, n = 1, 1, #source
	local function sauter(fin: number)
		local _, sauts = string.gsub(string.sub(source, i, fin), "\n", "")
		ligne += sauts
		i = fin + 1
	end
	local function ajouter(texte: string, fin: number)
		table.insert(resultat, {
			ligne = ligne,
			texte = texte,
			avant = string.sub(code, -80),
			appels = table.clone(pile),
			apres = string.sub(source, fin + 1, fin + 8),
		})
		code ..= "S"
		sauter(fin)
	end
	while i <= n do
		local c = string.sub(source, i, i)
		local long = string.match(source, "^%[(=*)%[", i)
		if string.sub(source, i, i + 1) == "--" then
			local niveau = string.match(source, "^%-%-%[(=*)%[", i)
			local fin
			if niveau then
				fin = select(2, string.find(source, "]" .. niveau .. "]", i, true))
			else
				fin = (string.find(source, "\n", i, true) or n + 1) - 1
			end
			sauter(fin or n)
		elseif long then
			local debut, fin = string.find(source, "]" .. long .. "]", i, true)
			ajouter(string.sub(source, i + #long + 2, (debut or n + 1) - 1), fin or n)
		elseif c == '"' or c == "'" or c == "`" then
			local j = i + 1
			while j <= n do
				local d = string.sub(source, j, j)
				if d == "\\" then
					j += 2
				elseif d == c or d == "\n" then
					break
				else
					j += 1
				end
			end
			ajouter(string.sub(source, i + 1, j - 1), j)
		else
			if c == "(" then
				table.insert(pile, string.match(code, "([%w_%.:]+)%s*$") or "")
			elseif c == ")" then
				table.remove(pile)
			elseif c == "\n" then
				ligne += 1
			end
			code ..= c
			if #code > 400 then
				code = string.sub(code, -200)
			end
			i += 1
		end
	end
	return resultat
end

local function visible(chaine: Chaine): boolean
	for _, appel in chaine.appels do
		if JOURNAUX[appel] then
			return false
		end
	end
	-- Champs `fr = ...` et `en = ...` : texte déjà donné dans les deux langues.
	if
		string.match(chaine.avant, "[%s{,]fr%s*=%s*$")
		or string.match(chaine.avant, "[%s{,]en%s*=%s*$")
	then
		return false
	end
	-- Retire les trous d'interpolation, les balises et les formats.
	local texte = string.gsub(chaine.texte, "%b{}", "")
	texte = string.gsub(texte, "<[%a/][^<>]*>", "")
	texte = string.gsub(texte, "\\n", " ")
	if ARTICULATIONS[texte] then
		return false
	end
	-- Lettres accentuées : octet 0xC3 (Latin-1) ou « œ ».
	if
		string.find(texte, "\195[\128-\150\152-\182\184-\191]") or string.find(texte, "œ", 1, true)
	then
		return true
	end
	if string.find(texte, "%a['’]?%s+%a%a") then
		return true
	end
	local seul = string.match(texte, "^(%a+)[%s:%.!%?]*$")
	if seul and MOTS[seul] then
		for _, motif in AVANT_NOM do
			if string.match(chaine.avant, motif) then
				return false
			end
		end
		return true
	end
	if string.find(texte, "%a%a") then
		for _, puits in PUITS do
			if string.match(chaine.avant, "%f[%a]" .. puits .. "%s*=%s*$") then
				return true
			end
		end
		local appel = chaine.appels[#chaine.appels]
		if appel and string.match(appel, ":Kick$") then
			return true
		end
	end
	return false
end

local function fichiers(dossier: string, liste: { string })
	local fs = require("@lune/fs")
	for _, nom in fs.readDir(dossier) do
		local chemin = dossier .. "/" .. nom
		if fs.isDir(chemin) then
			fichiers(chemin, liste)
		elseif string.match(nom, "%.lua$") then
			table.insert(liste, chemin)
		end
	end
end

-- Chapitres écrits comme Suite : chaque phrase y est en français et en anglais, côté serveur.
local function bilingue(chemin: string): boolean
	return FICHIERS_BILINGUES[chemin] == true
		or string.match(chemin, "^src/server/histoire/Chapitre%d+%.lua$") ~= nil
end

local function sources(): { [string]: { Chaine } }
	local fs = require("@lune/fs")
	local liste = {}
	for _, racine in RACINES do
		fichiers(racine, liste)
	end
	local lues = {}
	for _, chemin in liste do
		lues[chemin] = chaines(fs.readFile(chemin))
	end
	return lues
end

return function()
	if game ~= nil then
		return
	end

	local lues = sources()

	describe("Textes en dur", function()
		it("le découpage voit les textes et ignore commentaires et journaux", function()
			local function signalees(source: string): number
				local total = 0
				for _, chaine in chaines(source) do
					if visible(chaine) then
						total += 1
					end
				end
				return total
			end
			expect(signalees('label.Text = "Bonjour"')).to.equal(1)
			expect(signalees('button("Fermer") prompt.ActionText = "Go"')).to.equal(2)
			expect(signalees("x = `Niveau {n} à {m}`")).to.equal(1)
			expect(signalees('-- "Très bien"\n--[[ "Très bien" ]]\nwarn("échec très grave")')).to.equal(
				0
			)
			expect(signalees('part.Name = "Retour" x = Strings.get("commun_fermer")')).to.equal(0)
		end)

		it("aucun texte visible écrit dans le code", function()
			local problemes = {}
			for chemin, liste in lues do
				if bilingue(chemin) then
					continue
				end
				local trouvees = {}
				for _, chaine in liste do
					if visible(chaine) and not table.find(CHAINES[chemin] or {}, chaine.texte) then
						table.insert(trouvees, `{chemin}:{chaine.ligne} {chaine.texte}`)
					end
				end
				if #trouvees > (DETTE[chemin] or 0) then
					table.insert(problemes, table.concat(trouvees, "\n"))
				end
			end
			table.sort(problemes)
			assert(#problemes == 0, "\n" .. table.concat(problemes, "\n"))
		end)

		it("la dette et les exceptions désignent des fichiers qui existent encore", function()
			for _, table_ in { DETTE, CHAINES, FICHIERS_BILINGUES } :: { any } do
				for chemin in table_ do
					assert(lues[chemin] ~= nil, chemin .. " : ligne à retirer")
				end
			end
		end)

		it(
			"chaque module textes/ a les mêmes clés et formats en français et en anglais",
			function()
				local liste = {}
				fichiers("src/shared/data/textes", liste)
				for _, chemin in liste do
					local nom = string.match(chemin, "([^/]+)%.lua$")
					local pack = Loader.load("data", "textes/" .. nom)
					local ecarts = {}
					for genre, cles in Locale.verify(pack.fr, pack.en) do
						for _, cle in cles do
							table.insert(ecarts, genre .. ":" .. cle)
						end
					end
					assert(#ecarts == 0, nom .. " : " .. table.concat(ecarts, ", "))
				end
			end
		)

		it(
			"chaque clé demandée par le client ou le serveur existe en français et en anglais",
			function()
				-- Modules textes/ non listés dans StringsExtra : lus aussi (leurs écrans les chargent eux-mêmes).
				local fr, en = {}, {}
				local liste = {}
				fichiers("src/shared/data/textes", liste)
				for _, chemin in liste do
					local pack =
						Loader.load("data", "textes/" .. string.match(chemin, "([^/]+)%.lua$"))
					for cle in pack.fr do
						fr[cle] = true
					end
					for cle in pack.en do
						en[cle] = true
					end
				end
				local manquantes = {}
				for chemin, chainesDuFichier in lues do
					for _, chaine in chainesDuFichier do
						local appel = chaine.appels[#chaine.appels]
						local demandee = (appel == "Strings.get" or appel == "Texte.get")
							and string.match(chaine.avant, "%($") ~= nil
						local cle = chaine.texte
						if
							(demandee or string.match(cle, "^interfaces_[%w_]+$"))
							and string.match(cle, "^[%w_]+$")
							and not string.match(cle, "_$")
							and not string.match(chaine.apres, "^%s*%.%.")
						then
							local enFr = Strings.has(cle) or fr[cle]
							local enEn = StringsEn[cle]
								or MarketStringsEn[cle]
								or StringsExtra.en[cle]
								or en[cle]
							if not (enFr and enEn) then
								table.insert(manquantes, `{chemin}:{chaine.ligne} {cle}`)
							end
						end
					end
				end
				table.sort(manquantes)
				assert(#manquantes == 0, "\n" .. table.concat(manquantes, "\n"))
			end
		)
	end)
end
