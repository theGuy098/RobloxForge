--!nocheck
-- Un profil d'essai (sauvegarde à part) ne doit écrire dans aucun magasin du vrai jeu, et le jeu normal doit garder
-- exactement ses noms : une donnée rangée sous un autre nom serait introuvable. Lune seulement (lit les sources).
if game ~= nil then
	return function() end
end

local fs = (require :: any)("@lune/fs")
local luau = (require :: any)("@lune/luau")
local ServerConfig = (require :: any)("../src/shared/data/ServerConfig")

local CHEMIN = "src/server/persistence/NomMagasin.lua"

local nomMagasin = luau.load(luau.compile(fs.readFile(CHEMIN)), {
	debugName = CHEMIN,
	environment = setmetatable({
		game = {
			GetService = function()
				return {
					WaitForChild = function()
						return { data = { ServerConfig = "ServerConfig" } }
					end,
				}
			end,
		},
		require = function()
			return ServerConfig
		end,
	}, { __index = getfenv() }),
	injectGlobals = false,
})()

local function avec(profil, essai)
	local avant = ServerConfig.profile
	ServerConfig.profile = profil
	local ok, erreur = pcall(essai)
	ServerConfig.profile = avant
	assert(ok, erreur)
end

local function sources(dossier, liste)
	for _, nom in fs.readDir(dossier) do
		local chemin = dossier .. "/" .. nom
		if fs.isDir(chemin) then
			sources(chemin, liste)
		elseif string.sub(nom, -4) == ".lua" or string.sub(nom, -5) == ".luau" then
			liste[chemin] = string.gsub(fs.readFile(chemin), "%-%-[^\n]*", "")
		end
	end
	return liste
end

-- Tout ce qui ouvre un magasin ou un sujet partagé entre serveurs.
local OUVERTURES = {
	"GetDataStore",
	"GetOrderedDataStore",
	"GetGlobalDataStore",
	"GetSortedMap",
	"GetHashMap",
	"GetQueue",
	"PublishAsync",
	"SubscribeAsync",
}

local function constante(fichier, nom)
	local source = fs.readFile("src/server/services/" .. fichier .. ".lua")
	local valeur = string.match(source, "local " .. nom .. ' = "([^"]+)"')
	assert(valeur, fichier .. " : " .. nom .. " introuvable")
	return valeur
end

-- Les noms du jeu, lus là où ils sont écrits.
local function noms()
	local shared = "../src/shared/"
	local Classements = (require :: any)(shared .. "logic/LeaderboardFlow")
	local liste = {
		sauvegarde = ServerConfig.storeName,
		annuaire = ServerConfig.matchmaking.mapName,
		boutiques = (require :: any)(shared .. "data/BoutiquesData").store,
		guildes = (require :: any)(shared .. "data/GuildeJoueursData").storeName,
		contrats = constante("ContratJoueurService", "STORE_NAME"),
		quetesRares = constante("QueteRareService", "STORE_NAME"),
		erreurs = constante("ErrorTelemetryService", "STORE_NAME"),
		monde = constante("WorldStateService", "STORE_NAME"),
		sujetMonde = (require :: any)(shared .. "logic/WorldState").TOPIC,
		classement = Classements.STORE_PREFIX,
	}
	for _, board in Classements.BOARDS do
		liste["classement_" .. board] = Classements.storeName(board, 1800000000)
	end
	return liste
end

return function()
	describe("Noms des magasins", function()
		it("profil normal : la liste des noms est figée et rendue telle quelle", function()
			-- Ne changer une ligne ici que si les données déjà écrites sous ce nom ont été déplacées.
			local FIGES = {
				sauvegarde = "PlayerData_v1",
				annuaire = "ServerListings",
				boutiques = "Boutiques_v1",
				guildes = "GuildesJoueurs_v1",
				contrats = "ContratsJoueurs_v1",
				quetesRares = "QuetesRares_v1",
				erreurs = "ErrorLog_v1",
				monde = "Monde_v1",
				sujetMonde = "monde",
				classement = "RF_Classement",
				classement_boss_kills = "RF_Classement_boss_kills_2027-S02",
				classement_harvest = "RF_Classement_harvest_2027-S02",
				classement_craft = "RF_Classement_craft_2027-S02",
			}
			local lus = noms()
			for cle, attendu in FIGES do
				expect(lus[cle]).to.equal(attendu)
			end
			for cle in lus do
				assert(FIGES[cle], "nom non figé : " .. cle)
			end
			for profil, def in ServerConfig.profiles do
				if def.storeName == nil then
					avec(profil, function()
						for _, nom in FIGES do
							expect(nomMagasin(nom)).to.equal(nom)
						end
					end)
				end
			end
		end)

		it(
			"profil à sauvegarde propre : aucun nom du vrai jeu, et 50 caractères au plus",
			function()
				local reels = {}
				for _, nom in noms() do
					reels[nom] = true
				end
				local essais = 0
				for profil, def in ServerConfig.profiles do
					if def.storeName ~= nil then
						essais += 1
						expect(reels[def.storeName]).to.equal(nil)
						avec(profil, function()
							for nom in reels do
								local essai = nomMagasin(nom)
								expect(reels[essai]).to.equal(nil)
								assert(#essai <= 50, essai .. " : trop long pour un DataStore")
							end
						end)
					end
				end
				assert(essais > 0, "aucun profil d'essai")
			end
		)

		it("src/server : aucun magasin ouvert sans la fonction", function()
			local vus = 0
			for chemin, source in sources("src/server", {}) do
				for _, methode in OUVERTURES do
					for fin in string.gmatch(source, "%f[%w_]" .. methode .. "%f[^%w_]()") do
						vus += 1
						assert(
							string.match(source, "^%s*%(%s*NomMagasin%(", fin),
							`{chemin} : {methode} sans NomMagasin`
						)
						assert(
							string.find(source, "persistence.NomMagasin)", 1, true),
							chemin .. " : NomMagasin non chargé"
						)
					end
				end
				-- ProfileStore prend le nom de la sauvegarde du profil, déjà à part.
				for argument in string.gmatch(source, "ProfileStore%.[Nn]ew%(%s*([%w_%.]+)") do
					expect(argument).to.equal("ServerConfig.storeName")
				end
			end
			assert(vus >= 10, "la recherche ne trouve plus les ouvertures : " .. vus)
		end)
	end)
end
