--!nocheck
-- Contrôle de la page de l'arbre aux tailles de docs/refonte, sans toucher à scenes.luau.
-- Usage : lune run tools/interface/controler_arbre [taille|tout] [fr|en|tout] [scène]
-- Vérifie aussi qu'au plus 80 nœuds sont dessinés.
local process = require("@lune/process")

local Controle = require("./controle")
local Faux = require("./faux_roblox")
local pack = require("../../src/shared/data/textes/Arbre")
local Audit = require("./audit")

local monde = Faux.monde
-- Scenes.ouvre pose ses drapeaux sur ServerConfig : on y ajoute le nôtre, et le vrai HUD enregistre la page.
Faux.monde = function(ecran)
	local world = monde(ecran)
	world.controle = Controle
	world.texte = function(cle)
		return pack[world.langue][cle]
	end
	setmetatable(world.retouches, {
		__newindex = function(retouches, chemin, retouche)
			if chemin == "src/shared/data/ServerConfig.lua" then
				rawset(retouches, chemin, function(config)
					retouche(config)
					config.features.arbreMarque = true
				end)
			else
				rawset(retouches, chemin, retouche)
			end
		end,
	})
	return world
end

local noms = require("./scene_arbre")
local size, language = process.args[1], process.args[2]
local count, maximum = 0, 0

local function visite(world)
	local n = 0
	for _, e in Controle.affiches(world) do
		local parent = e.node.Parent
		if
			e.node:IsA("TextButton")
			and parent
			and parent.Parent
			and parent.Parent.Name == "Toile"
		then
			n += 1
		end
	end
	maximum = math.max(maximum, n)
	if n > 80 then
		count += 1
		print(`   {n} nœuds dessinés`)
	end
end

-- Sans taille : cinq écrans (petits téléphones, tablette, ordinateur). Une taille doit exister dans scenes.luau.
local tailles = if size and size ~= "tout"
	then { size }
	else { "640x360", "667x375", "844x390", "1024x768", "1280x720" }

for _, taille in tailles do
	for _, name in noms do
		if process.args[3] == nil or process.args[3] == name then
			for _, row in Audit.lance(taille, language, name, visite) do
				print(`== {row.ecran} {row.langue} {row.scene}`)
				for _, line in row.fautes do
					count += 1
					print("   " .. line)
				end
			end
		end
	end
end
print(`{count} faute(s), {maximum} nœuds dessinés au plus`)
if count > 0 then
	process.exit(1)
end
