--!nocheck
-- Contrôle du confort de lecture : les scènes de l'interface au texte le plus grand (et un mode daltonien), comparées
-- aux mêmes scènes en réglages par défaut. N'affiche que les fautes nouvelles.
-- Usage : lune run tools/interface/controler_confort <taille> <fr|en> [échelle] [mode] [scène]
local process = require("@lune/process")

local Controle = require("./controle")
local Faux = require("./faux_roblox")
local Scenes = require("./scenes")

local taille, langue = process.args[1], process.args[2]
local echelle = tonumber(process.args[3]) or 1.3
local mode = process.args[4] or "deuteranopia"
local seule = process.args[5]

local function passe(ecran, reglages)
	local w = Scenes.ouvre(ecran, langue)
	if reglages then
		w.module("src/shared/data/ServerConfig.lua").features.confortLecture = true
		w.player:SetAttribute("Acces_textScale", echelle)
		w.player:SetAttribute("Acces_colorblind", mode)
		w.fait(function()
			w.module("src/client/ui/ConfortLecture.lua").start()
		end)
		w.avance(0.5)
	end
	table.clear(w.errors)
	local resultats = {}
	for _, scene in Scenes.liste do
		if seule == nil or table.find(string.split(seule, ","), scene.name) then
			local t0 = os.clock()
			Scenes.repos(w)
			local ok, message = pcall(scene.run, w)
			if not ok then
				table.insert(w.errors, tostring(message))
			end
			w.avance(0.3)
			local fautes, connues = {}, {}
			for tour = 0, 12 do
				if tour > 0 and not (scene.fenetre and Controle.defile(w)) then
					break
				end
				for _, ligne in Controle.fautes(w, scene, Faux) do
					local cle = string.gsub(string.gsub(ligne, "%[[^%]]*%]", ""), "%d+x%d+", "")
					if not connues[cle] then
						connues[cle] = ligne
						table.insert(fautes, cle)
					end
				end
			end
			for _, erreur in w.errors do
				local cle = "erreur du code : " .. string.sub(erreur, 1, 300)
				connues[cle] = cle
				table.insert(fautes, cle)
			end
			table.clear(w.errors)
			resultats[scene.name] = { fautes = fautes, lignes = connues }
			if process.env.CHRONO then
				print(
					string.format("  %s %s %.1f s", tostring(reglages), scene.name, os.clock() - t0)
				)
			end
		end
	end
	return resultats
end

local total, anciennes = 0, 0
for _, ecran in Scenes.ecrans do
	if ecran.name == taille then
		local avant, apres = passe(ecran, false), passe(ecran, true)
		for _, scene in Scenes.liste do
			local a, b = avant[scene.name], apres[scene.name]
			if a and b then
				anciennes += #a.fautes
				for _, cle in b.fautes do
					if not a.lignes[cle] then
						total += 1
						print(`{scene.name} | {b.lignes[cle]}`)
					end
				end
			end
		end
	end
end
print(
	`{taille} {langue} x{echelle} {mode} : {total} faute(s) nouvelle(s), {anciennes} déjà là en réglages par défaut`
)
