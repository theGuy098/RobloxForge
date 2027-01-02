--!nocheck
-- Contrôle du voyage (drapeau `voyage`) : carte, fiche, brouillard, panneau de trajet. PLANCHE=<fichier.json> écrit les
-- rectangles de chaque scène, pour les dessiner. Usage : lune run tools/interface/controler_voyage [taille|tout] [fr|en|tout] [scène]
local process = require("@lune/process")

local Controle = require("./controle")
local Faux = require("./faux_roblox")
local Scenes = require("./scenes")
local Carte = require("./scene_voyage")
local balade = Carte.monde

local taille, langue, seule = process.args[1], process.args[2], process.args[3]

local function veut(valeur, nom)
	return valeur == nil or valeur == "tout" or valeur == nom
end

local fs = require("@lune/fs")
local serde = require("@lune/serde")
local planche = process.env.PLANCHE
local shots = {}

local function rgb(c)
	return if c
		then { math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) }
		else nil
end

local function capture(world)
	world.layout()
	local items = {}
	for _, entry in world.ecrans do
		if entry.gui.Enabled then
			for _, item in entry.items do
				local node = item.node
				local function read(name)
					local ok, value = pcall(function()
						return node[name]
					end)
					return if ok then value else nil
				end
				local r, clip = item.rect, item.clip
				table.insert(items, {
					r = { r.x0, r.y0, r.x1, r.y1 },
					clip = if clip then { clip.x0, clip.y0, clip.x1, clip.y1 } else nil,
					bg = rgb(read("BackgroundColor3")),
					fond = read("BackgroundTransparency") or 0,
					text = if item.text then item.text.content else nil,
					tr = if item.text then rgb(read("TextColor3")) else nil,
				})
			end
		end
	end
	return items
end

local total, jouees = 0, 0
for _, ecran in Scenes.ecrans do
	for _, code in { "fr", "en" } do
		if veut(taille, ecran.name) and veut(langue, code) then
			local w = balade(ecran, code)
			for _, scene in Carte.liste do
				if veut(seule, scene.name) then
					Carte.repos(w)
					local ok, message = pcall(scene.run, w)
					local fautes, connues = {}, {}
					if not ok then
						table.insert(fautes, "scène : " .. tostring(message))
					end
					for _ = 1, 8 do
						for _, ligne in Controle.fautes(w, scene, Faux) do
							local cle = string.gsub(ligne, "%[[^%]]*%]", "")
							if not connues[cle] then
								connues[cle] = true
								table.insert(fautes, ligne)
							end
						end
						if not scene.fenetre or not Controle.defile(w) then
							break
						end
					end
					for _, texte in w.errors do
						table.insert(fautes, "erreur du code : " .. string.sub(texte, 1, 500))
					end
					for _, texte in w.avertissements do
						table.insert(fautes, "avertissement : " .. string.sub(texte, 1, 300))
					end
					table.clear(w.errors)
					table.clear(w.avertissements)
					jouees += 1
					if planche then
						table.insert(
							shots,
							{
								nom = `{ecran.name} {code} {scene.name}`,
								w = ecran.width,
								h = ecran.height,
								items = capture(w),
							}
						)
					end
					if #fautes > 0 then
						print(`== {ecran.name} {code} {scene.name}`)
						for _, ligne in fautes do
							total += 1
							print("   " .. ligne)
						end
					end
				end
			end
		end
	end
end
if planche then
	fs.writeFile(planche, serde.encode("json", shots))
end
print(`{jouees} scènes, {total} faute(s)`)
if total > 0 then
	process.exit(1)
end
