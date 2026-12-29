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
-- Les textes ne sont pas encore inscrits dans StringsExtra : on les y ajoute pour le contrôle.
Faux.monde = function(ecran)
	local world = monde(ecran)
	world.controle = Controle
	world.texte = function(cle)
		return pack[world.langue][cle]
	end
	world.retouches["src/shared/data/StringsExtra.lua"] = function(extra)
		for key, text in pack.fr do
			extra.fr[key] = text
		end
		for key, text in pack.en do
			extra.en[key] = text
		end
	end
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

-- Sans taille : quatre écrans (petit téléphone, téléphone du créateur, tablette, ordinateur), environ une minute.
-- « tout » : les treize tailles, environ trois minutes.
local tailles = if size then { size } else { "640x360", "814x380", "1024x768", "1280x720" }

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
