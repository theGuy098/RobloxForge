--!nocheck
-- Contrôle du profil `tranche` sur le téléphone (tous ses drapeaux, éléments montés ensemble).
-- Usage : lune run tools/interface/controler_tranche [taille|tout] [fr|en|tout] [scène]
-- Sans taille : les quatre tailles demandées, le petit téléphone et celui du créateur (bords 27), en environ une minute.
local fs = require("@lune/fs")
local process = require("@lune/process")
local serde = require("@lune/serde")

require("./scene_tranche")
local Audit = require("./audit")

local size, language, scene = process.args[1], process.args[2], process.args[3]
Audit.chrono = process.env.CHRONO ~= nil
local tailles = if size
	then { size }
	else { "667x375", "667x375-bords27", "814x380", "844x390", "932x430", "1280x720" }

-- `IMAGES=<dossier>` : écrit aussi, en JSON, ce que chaque scène affiche (au format de apercu_carte.py), pour en faire
-- des images.
local dossier = process.env.IMAGES
local function rvb(c)
	return { math.round(c.R * 255), math.round(c.G * 255), math.round(c.B * 255) }
end
local function ecrit(world, scene, ecran, langue)
	world.layout()
	local objets = {}
	local entrees = table.clone(world.ecrans)
	table.sort(entrees, function(a, b)
		return a.gui.DisplayOrder < b.gui.DisplayOrder
	end)
	for _, entree in entrees do
		if entree.gui.Enabled then
			for _, item in entree.items do
				local node = item.node
				local coin = node:FindFirstChildOfClass("UICorner")
				local contour = node:FindFirstChildOfClass("UIStroke")
				local r, c = item.rect, item.clip
				local o = {
					nom = node.Name,
					rect = { r.x0, r.y0, r.x1, r.y1 },
					clip = { c.x0, c.y0, c.x1, c.y1 },
					alpha = item.alpha,
					fond = rvb(node.BackgroundColor3),
					vide = node.BackgroundTransparency,
					tourne = node.Rotation,
					rond = if coin
						then math.max(coin.CornerRadius.Offset, coin.CornerRadius.Scale * 1000)
						else 0,
				}
				if contour and contour.Enabled then
					o.trait = { rvb(contour.Color), contour.Thickness }
				end
				if item.text and item.text.content ~= "" then
					local t = item.text.rect
					o.texte = {
						contenu = item.text.content,
						corps = item.text.size,
						couleur = rvb(node.TextColor3),
						rect = { t.x0, t.y0, t.x1, t.y1 },
						police = node.Font.Name,
						vide = node.TextTransparency,
						x = node.TextXAlignment.Name,
					}
				end
				table.insert(objets, o)
			end
		end
	end
	local zones = {}
	local HudLayout = world.module("src/shared/logic/HudLayout.lua")
	for _, id in { "jump", "joystick" } do
		if ecran.touch then
			local z = HudLayout.rect(
				{ name = "", width = ecran.width, height = ecran.height, insets = ecran.insets },
				HudLayout.get(id)
			)
			table.insert(zones, { z.x0, z.y0, z.x1, z.y1 })
		end
	end
	fs.writeFile(
		`{dossier}/{ecran.name}_{langue}_{scene.name}.json`,
		serde.encode("json", { w = ecran.width, h = ecran.height, objets = objets, zones = zones })
	)
end

local count = 0
for _, taille in tailles do
	for _, row in Audit.lance(taille, language, scene, if dossier then ecrit else nil) do
		print(`== {row.ecran} {row.langue} {row.scene}`)
		for _, line in row.fautes do
			count += 1
			print("   " .. line)
		end
	end
end
print(`{count} faute(s)`)
if count > 0 then
	process.exit(1)
end
