--!nocheck
-- Affiche le tableau des drapeaux de ServerConfig.features et leur état. Lancer depuis la racine du dépôt :
--   lune run tools/lune/check_flags
-- Code de sortie 1 si un drapeau n'est pas un booléen (la configuration est alors invalide).

local process = require("@lune/process")
local ServerConfig = require("../../src/shared/data/ServerConfig")

-- Drapeaux à garder coupés tant qu'ils ne sont pas validés en Studio. Liste reprise de tests/FeatureFlags.spec.lua :
-- à mettre à jour dans les deux fichiers quand un drapeau est validé.
local RISQUES = {
	social = true,
	quests = true,
	rewards = true,
	cinematics = true,
	dialogue = true,
	monetisation = true,
	bossTelegraph = true,
	settingsScreen = true,
	loadingScreen = true,
	dayNightWeather = true,
	audioMix = true,
	characterSheet = true,
}

local noms = {}
for nom in ServerConfig.features do
	table.insert(noms, nom)
end
table.sort(noms)

local actifs = 0
local risquesActifs = 0
local invalides = 0

print(string.format("%-18s %-7s %s", "Drapeau", "État", "Remarque"))
print(string.rep("-", 52))
for _, nom in noms do
	local valeur = ServerConfig.features[nom]
	local remarque = ""
	if type(valeur) ~= "boolean" then
		invalides += 1
		remarque = "VALEUR NON BOOLÉENNE"
	else
		if valeur then
			actifs += 1
		end
		if RISQUES[nom] then
			remarque = "risqué"
			if valeur then
				risquesActifs += 1
				remarque = "risqué : ACTIF, à valider en Studio"
			end
		end
	end
	local etat = if valeur == true
		then "actif"
		elseif valeur == false then "coupé"
		else tostring(valeur)
	print(string.format("%-18s %-7s %s", nom, etat, remarque))
end

print(string.rep("-", 52))
print(
	string.format(
		"%d drapeaux, %d actifs, %d risqués actifs, %d invalides",
		#noms,
		actifs,
		risquesActifs,
		invalides
	)
)

if invalides > 0 then
	process.exit(1)
end
