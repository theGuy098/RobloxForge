--!nocheck
-- Joue les scripts d'envoi préparés dans une place simulée vide : poser, reposer, vérifier, activer, abîmer, retirer.
-- Usage : lune run tools/demarrage/essayer_envoi balade
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local process = require("@lune/process")
local serde = require("@lune/serde")
local Faux = require("../interface/faux_roblox")

local profil = process.args[1] or "balade"
local dossier = ".claude/envoi/" .. profil .. "/"
local fichiers = {}
for _, nom in fs.readDir(dossier) do
	if string.find(nom, "%.json$") or string.find(nom, "%.luau$") then
		fichiers[nom] = fs.readFile(dossier .. nom)
	end
end
local monde = Faux.monde({
	width = 844,
	height = 390,
	insets = { top = 58, bottom = 0, left = 0, right = 0 },
})
local env, jeu = monde.env, monde.env.game
jeu.PlaceId = 137621574860810
for _, enfant in jeu:GetService("ReplicatedStorage"):GetChildren() do
	enfant:Destroy()
end
local http = jeu:GetService("HttpService")
http.GetAsync = function(_, adresse)
	return fichiers[string.match(adresse, "/([%w_%.]+)$")]
end
http.JSONDecode = function(_, texte)
	return serde.decode("json", texte)
end
local starter = env.Instance.new("Folder")
starter.Name = "StarterPlayerScripts"
starter.Parent = jeu:GetService("StarterPlayer")

local function joue(nom)
	local resultat = monde.fait(function()
		return luau.load(luau.compile(fichiers[nom]), { debugName = nom, environment = env })()
	end)
	print(`{nom} -> {resultat}`)
	assert(#monde.errors == 0, monde.errors[1])
	return resultat
end
local serveur = jeu:GetService("ServerScriptService")
joue("1_poser.luau")
assert(string.find(joue("1_poser.luau"), " 0 écrits"), "le second envoi réécrit des modules")
assert(serveur.Server.Enabled == false, "script d'entrée allumé trop tôt")
assert(string.find(joue("2_verifier.luau"), " 0 écart"), "écarts après l'envoi")
local config = jeu:GetService("ReplicatedStorage").Shared.data.ServerConfig
config.Source ..= " "
assert(string.find(joue("3_activer.luau"), " 1 écart"), "un module abîmé n'est pas vu")
assert(serveur.Server.Enabled == false, "allumé malgré un écart")
joue("1_poser.luau")
joue("3_activer.luau")
assert(
	serveur.Server.Enabled == true and starter.Client.Enabled == true,
	"scripts restés éteints"
)
joue("retirer.luau")
assert(
	#serveur:GetChildren() == 0 and #starter:GetChildren() == 0,
	"du code reste après le retrait"
)
print("envoi simulé : tout est bon")
