--!nocheck
-- Écrit en JSON tout ce qu'affiche une scène de la carte (rectangles, couleurs, textes, images), pour
-- tools/interface/apercu_carte.py qui en fait une image. Usage :
--   lune run tools/interface/apercu_carte <fichier.json> <taille> <fr|en> <scène>
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

local Balade = require("./balade_carte")
local Carte = require("./scene_carte")
local Scenes = require("./scenes")

local fichier, taille, langue, nom =
	process.args[1], process.args[2], process.args[3], process.args[4]

local function rvb(c)
	return { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) }
end
local function rect(r)
	return { r.x0, r.y0, r.x1, r.y1 }
end

for _, ecran in Scenes.ecrans do
	if ecran.name == taille then
		local w = Balade(ecran, langue, true)
		for _, scene in Carte.liste do
			if scene.name == nom then
				Carte.repos(w)
				scene.run(w)
			end
		end
		assert(#w.errors == 0, w.errors[1])
		w.layout()
		local sortie = {}
		for _, entree in w.ecrans do
			if entree.gui.Enabled then
				for _, item in entree.items do
					local node = item.node
					local coin = node:FindFirstChildOfClass("UICorner")
					local contour = node:FindFirstChildOfClass("UIStroke")
					local o = {
						nom = node.Name,
						rect = rect(item.rect),
						clip = rect(item.clip),
						alpha = item.alpha,
						fond = rvb(node.BackgroundColor3),
						vide = node.BackgroundTransparency,
						tourne = node.Rotation,
						rond = if coin
							then math.max(coin.CornerRadius.Offset, coin.CornerRadius.Scale * 1000)
							else 0,
					}
					if contour then
						o.trait = { rvb(contour.Color), contour.Thickness }
					end
					if item.text and item.text.content ~= "" then
						o.texte = {
							contenu = node.Text,
							corps = item.text.size,
							couleur = rvb(node.TextColor3),
							rect = rect(item.text.rect),
							police = node.Font.Name,
							vide = node.TextTransparency,
							x = node.TextXAlignment.Name,
							bord = if node.TextStrokeTransparency < 1
								then rvb(node.TextStrokeColor3)
								else nil,
						}
					end
					if node.ClassName == "ImageLabel" and node.Image ~= "" then
						o.image = node.Image
						local d, t = node.ImageRectOffset, node.ImageRectSize
						o.zone = { d.X, d.Y, t.X, t.Y }
					end
					table.insert(sortie, o)
				end
			end
		end
		fs.writeFile(
			fichier,
			serde.encode("json", { w = ecran.width, h = ecran.height, objets = sortie })
		)
		print(#sortie .. " objets")
	end
end
