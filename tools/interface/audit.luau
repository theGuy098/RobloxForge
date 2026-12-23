--!nocheck
-- Déroule les scènes sur les écrans demandés et renvoie les fautes, scène par scène.
local Controle = require("./controle")
local Faux = require("./faux_roblox")
local Scenes = require("./scenes")

local Audit = {}

local function wanted(value, name)
	return value == nil or value == "tout" or value == name
end

-- `visite(monde, scene, ecran, langue)` : facultatif, appelé une fois la scène montée (aperçus).
function Audit.lance(size, language, only, visite)
	local rows = {}
	for _, ecran in Scenes.ecrans do
		for _, langue in { "fr", "en" } do
			if wanted(size, ecran.name) and wanted(language, langue) then
				local world = Scenes.ouvre(ecran, langue)
				local function row(name, faults)
					if #faults > 0 then
						table.insert(rows, { ecran = ecran.name, langue = langue, scene = name, fautes = faults })
					end
				end
				local function failures(name)
					local out = {}
					for _, text in world.errors do
						table.insert(out, "erreur du code : " .. string.sub(text, 1, 400))
					end
					for _, text in world.avertissements do
						table.insert(out, "avertissement : " .. string.sub(text, 1, 300))
					end
					table.clear(world.errors)
					table.clear(world.avertissements)
					row(name, out)
				end
				failures("démarrage")
				for _, scene in Scenes.liste do
					if wanted(only, scene.name) then
						local t0 = os.clock()
						Scenes.repos(world)
						local t1 = os.clock()
						local ok, message = pcall(scene.run, world)
						if not ok then
							table.insert(world.errors, tostring(message))
						end
						failures(scene.name)
						if visite then
							visite(world, scene, ecran, langue)
						end
						local t2 = os.clock()
						-- Le haut de la page, puis tout ce qu'on découvre en faisant défiler.
						local faults, known = Controle.fautes(world, scene, Faux), {}
						for _, line in faults do
							known[line] = true
						end
						for _ = 1, 12 do
							if not scene.fenetre or not Controle.defile(world) then
								break
							end
							for _, line in Controle.fautes(world, scene, Faux) do
								-- Les positions changent avec le défilement : une faute se reconnaît à ses noms.
								local key = string.gsub(line, "%[[^%]]*%]", "")
								if not known[line] and not known[key] then
									known[key] = true
									table.insert(faults, line)
								end
							end
						end
						row(scene.name, faults)
						if Audit.chrono then
							print(string.format("%-24s repos %.1f scène %.1f contrôle %.1f", scene.name, t1 - t0, t2 - t1, os.clock() - t2))
						end
						if scene.titre then
							break
						end
					end
				end
			end
		end
	end
	return rows
end

return Audit
