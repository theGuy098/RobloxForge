--!nocheck
-- Les groupes d'essai de docs/reprise/ESSAI_STUDIO.md : chaque drapeau existe, ce dont il a besoin est allumé avant
-- ou avec lui, et les modules de données et de logique se chargent avec le groupe allumé. Lune seulement.
if game ~= nil then
	return function() end
end

local fs = (require :: any)("@lune/fs")
local luau = (require :: any)("@lune/luau")
local Faux = (require :: any)("../tools/interface/faux_roblox")
local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")

-- Dans l'ordre de la fiche ; chaque groupe s'ajoute aux précédents et au profil `tranche`.
local GROUPES = {
	{ "pageCompetences", "pageBoss", "rewards" },
	{ "pnjVivants", "ambianceRegions", "petitsObjets3d" },
	{ "ecranMort" },
	{ "recolteRegions", "pecheRegions" },
	{ "contratsRegions", "guildeJoueurs", "etageGuilde" },
	{ "boutiquesLouees", "contratsJoueurs" },
	{ "presenceRecit", "chapitre4", "quetesRares" },
	{ "donjonsChapitres", "donjonsFin", "bossPhasesNouveaux" },
	{ "hazards", "rifts" },
	{ "worldState", "chantiers", "cityAttacks" },
	{ "pvp", "crime", "prison", "gardes" },
}

-- Vérifié dans les deux init et les services.
local BESOINS = {
	ecranMort = { "death" },
	recolteRegions = { "recolte" },
	pecheRegions = { "peche" },
	contratsRegions = { "guilde" },
	etageGuilde = { "guildeJoueurs" },
	presenceRecit = { "story" },
	chapitre4 = { "story" },
	donjonsChapitres = { "dungeons" },
	donjonsFin = { "dungeons" },
	bossPhasesNouveaux = { "bossTelegraph" },
	chantiers = { "worldState" },
	cityAttacks = { "worldState" },
	pvp = { "death" },
	crime = { "pvp" },
	prison = { "crime", "gardes" },
	gardes = { "crime", "prison" },
}

-- Modules à charger : toutes les données et la logique partagées, et les récits et donjons du serveur.
local function modules(dossier, liste)
	for _, nom in fs.readDir(dossier) do
		local chemin = dossier .. "/" .. nom
		if fs.isDir(chemin) then
			modules(chemin, liste)
		elseif string.sub(nom, -4) == ".lua" then
			table.insert(liste, chemin)
		end
	end
	return liste
end

-- Le faux monde ne monte pas src/server : ces modules sont chargés ici, avec leur repli hors Roblox (`game` absent).
local function chargeurServeur(w)
	local charges = {}
	local function charger(chemin)
		if string.sub(chemin, 1, 11) == "src/shared/" then
			return w.module(chemin)
		end
		if charges[chemin] == nil then
			local dossier = string.match(chemin, "^(.*)/")
			local env = setmetatable({
				require = function(cible)
					local morceaux = string.split(dossier, "/")
					for _, morceau in string.split(cible, "/") do
						if morceau == ".." then
							table.remove(morceaux)
						elseif morceau ~= "." then
							table.insert(morceaux, morceau)
						end
					end
					return charger(table.concat(morceaux, "/") .. ".lua")
				end,
			}, {
				__index = function(_, cle)
					if cle == "game" or cle == "script" then
						return nil
					end
					return w.env[cle]
				end,
			})
			charges[chemin] = luau.load(luau.compile(fs.readFile(chemin)), {
				debugName = chemin,
				environment = env,
				injectGlobals = false,
			})()
		end
		return charges[chemin]
	end
	return charger
end

local function allumes(jusqua)
	local on = {}
	for _, nom in ServerConfig.profiles.tranche.features do
		on[nom] = true
	end
	for i = 1, jusqua do
		for _, nom in GROUPES[i] do
			on[nom] = true
		end
	end
	return on
end

return function()
	describe("Groupes d'essai des drapeaux", function()
		it(
			"chaque drapeau est déclaré, cité dans la fiche, et ses besoins sont allumés",
			function()
				local fiche = fs.readFile("docs/reprise/ESSAI_STUDIO.md")
				for i, groupe in GROUPES do
					local on = allumes(i)
					for _, nom in groupe do
						assert(ServerConfig.features[nom] ~= nil, "drapeau non déclaré : " .. nom)
						assert(
							string.find(fiche, "`" .. nom .. "`", 1, true),
							"absent de la fiche : " .. nom
						)
						for _, besoin in BESOINS[nom] or {} do
							assert(on[besoin], nom .. " demande " .. besoin)
						end
					end
				end
			end
		)

		for i, groupe in GROUPES do
			it("se charge : " .. table.concat(groupe, ", "), function()
				local w = Faux.monde({
					width = 640,
					height = 360,
					insets = { left = 0, right = 0, top = 36, bottom = 0 },
					touch = true,
					langue = "fr",
				})
				local features = w.module("src/shared/data/ServerConfig.lua").features
				for nom in allumes(i) do
					features[nom] = true
				end
				local serveur = chargeurServeur(w)
				local liste = modules("src/shared/data", {})
				modules("src/shared/logic", liste)
				for _, chemin in liste do
					local ok, erreur = pcall(w.module, chemin)
					assert(ok, chemin .. " : " .. tostring(erreur))
				end
				local recits = modules("src/server/histoire", {})
				modules("src/server/donjons", recits)
				for _, chemin in recits do
					local ok, erreur = pcall(serveur, chemin)
					assert(ok, chemin .. " : " .. tostring(erreur))
				end
				assert(#w.errors == 0, w.errors[1])
			end)
		end
	end)
end
