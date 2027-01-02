--!nocheck
-- Contrôle des pages récentes, sans toucher à scenes.luau.
-- Usage : lune run tools/interface/controler_revue [taille|tout] [fr|en|tout] [début du nom de scène]
-- PLANCHE=<fichier.json> écrit aussi les rectangles de chaque scène, pour les dessiner.
local process = require("@lune/process")
local fs = require("@lune/fs")
local serde = require("@lune/serde")

local Faux = require("./faux_roblox")
local PACKS = {
	"Etage",
	"ProjetsGuilde",
	"GuildeJoueurs",
	"Boutiques",
	"ContratsJoueurs",
	"CompetencesBoss",
	"Chantier",
	"Monde",
	"Crime",
	"Gardes",
	"EcranMort",
	"FenetreDonjon",
	"Donjon",
	"DonjonsSuite",
	"DonjonsFin",
	"Montures",
}
local packs = {}
for _, name in PACKS do
	packs[name] = require("../../src/shared/data/textes/" .. name)
end
local monde = Faux.monde
-- La place n'enregistre peut-être pas encore tous ces textes : on ajoute ceux qui manquent.
Faux.monde = function(ecran)
	local world = monde(ecran)
	world.retouches["src/shared/data/StringsExtra.lua"] = function(extra)
		for _, pack in packs do
			for key, text in pack.fr do
				extra.fr[key] = extra.fr[key] or text
			end
			for key, text in pack.en do
				extra.en[key] = extra.en[key] or text
			end
		end
	end
	return world
end

local noms = require("./scene_revue")
local Audit = require("./audit")

local size, language = process.args[1], process.args[2]
local only = process.args[3]
local planche = process.env.PLANCHE
local shots = {}

local function rgb(c)
	return if c
		then { math.floor(c.R * 255), math.floor(c.G * 255), math.floor(c.B * 255) }
		else nil
end

local function capture(world, current, ecran, langue)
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
					tr = if item.text
						then {
							item.text.rect.x0,
							item.text.rect.y0,
							item.text.rect.x1,
							item.text.rect.y1,
						}
						else nil,
					size = if item.text then item.text.size else nil,
					fg = if item.text then rgb(read("TextColor3")) else nil,
				})
			end
		end
	end
	table.insert(shots, {
		ecran = ecran.name,
		langue = langue,
		scene = current.name,
		w = ecran.width,
		h = ecran.height,
		items = items,
	})
end

local count = 0
for _, name in noms do
	if only == nil or string.sub(name, 1, #only) == only then
		for _, row in Audit.lance(size, language, name, planche and capture) do
			print(`== {row.ecran} {row.langue} {row.scene}`)
			for _, line in row.fautes do
				count += 1
				print("   " .. line)
			end
		end
	end
end
if planche then
	fs.writeFile(planche, serde.encode("json", shots))
end
print(`{count} faute(s)`)
if count > 0 then
	process.exit(1)
end
