--!nocheck
-- Palette de l'interface : contrastes lisibles, formes de rareté, et aucune couleur écrite en chiffres dans les pages.

-- Palette vit côté client : Studio la prend dans StarterPlayer, Lune lit le fichier.
local function loadPalette(): any
	if game ~= nil then
		local scripts = game:GetService("StarterPlayer"):WaitForChild("StarterPlayerScripts")
		return require(scripts:WaitForChild("Client").ui.Palette)
	end
	return require("../src/client/ui/Palette")
end
local Palette = loadPalette()

local UI = "src/client/ui"

-- Fichiers qui gardent des couleurs en chiffres, avec la raison. Tout autre fichier de src/client/ui doit passer
-- par Theme. Retirer une ligne ici est toujours une bonne nouvelle ; en ajouter une demande une vraie raison.
local EXCEPTIONS = {
	["MenuScene.lua"] = "matières du décor 3D de l'écran titre, pas une couleur d'interface",
	["MenuCharacter.lua"] = "tissu et cuir du personnage 3D de l'écran titre",
	["MenuLighting.lua"] = "lumière et brume du décor 3D de l'écran titre",
	["DialoguePanel.lua"] = "confié à un autre chantier ; à passer sur Theme quand il sera rendu",
}

-- Fichiers .lua sous un dossier, chemins relatifs à ce dossier.
local function luaFiles(fs: any, folder: string, prefix: string, out: { string })
	for _, name in fs.readDir(folder) do
		local path = folder .. "/" .. name
		if fs.isDir(path) then
			luaFiles(fs, path, prefix .. name .. "/", out)
		elseif string.match(name, "%.lua$") then
			table.insert(out, prefix .. name)
		end
	end
end

-- Lignes qui écrivent une couleur en chiffres (les conversions de données, comme fromRGB(t[1], ...), passent).
local function literalColors(source: string): { number }
	local found = {}
	local index = 0
	for line in string.gmatch(source .. "\n", "(.-)\n") do
		index += 1
		local code = string.gsub(line, "%-%-.*$", "")
		if
			string.find(code, "Color3%.fromRGB%(%s*%d")
			or string.find(code, "Color3%.new%(%s*[%d%.%)]")
			or string.find(code, "Color3%.fromHSV%(%s*%d")
			or string.find(code, "Color3%.fromHex%(")
			or string.find(code, "BrickColor%.")
		then
			table.insert(found, index)
		end
	end
	return found
end

return function()
	describe("Palette : lisibilité", function()
		it("calcule le contraste comme la norme WCAG", function()
			expect(math.abs(Palette.contrast({ 0, 0, 0 }, { 255, 255, 255 }) - 21) < 0.01).to.equal(
				true
			)
			expect(math.abs(Palette.contrast({ 90, 90, 90 }, { 90, 90, 90 }) - 1) < 1e-6).to.equal(
				true
			)
			-- Valeur publiée dans le plan directeur, §20.2.
			local ink = Palette.contrast({ 43, 33, 24 }, { 244, 237, 222 })
			expect(math.abs(ink - 13.5) < 0.1).to.equal(true)
		end)

		it("chaque couple texte et fond atteint 4,5", function()
			local problems = {}
			for _, pair in Palette.pairs do
				local front, back = Palette.find(pair[1]), Palette.find(pair[2])
				assert(front ~= nil, pair[1] .. " n'existe pas")
				assert(back ~= nil, pair[2] .. " n'existe pas")
				local ratio = Palette.contrast(front, back)
				if ratio < Palette.MIN_CONTRAST then
					table.insert(
						problems,
						string.format("%s sur %s : %.2f", pair[1], pair[2], ratio)
					)
				end
			end
			assert(#problems == 0, table.concat(problems, " ; "))
		end)

		it("chaque rareté se lit sur la page, sur l'en-tête et sur la nuit", function()
			local problems = {}
			for _, id in Palette.rarityOrder do
				local entry = Palette.rarity[id]
				for _, case in
					{
						{ entry.day, Palette.day.paper, "ivoire" },
						{ entry.day, Palette.day.paperDeep, "ivoire foncé" },
						{ entry.night, Palette.night.paper, "nuit" },
						{ entry.night, Palette.night.paperDeep, "nuit claire" },
					}
				do
					local ratio = Palette.contrast(case[1], case[2])
					if ratio < Palette.MIN_CONTRAST then
						table.insert(
							problems,
							string.format("%s sur %s : %.2f", id, case[3], ratio)
						)
					end
				end
			end
			assert(#problems == 0, table.concat(problems, " ; "))
		end)

		it("la lettre d'une pastille de matériau se lit sur toutes les familles", function()
			local problems = {}
			for family, color in Palette.family do
				if family ~= "lettre" then
					local ratio = Palette.contrast(Palette.family.lettre, color)
					-- Lettres énormes (la moitié de l'icône) : 3 suffit d'après la norme pour un grand texte.
					if ratio < 3 then
						table.insert(problems, string.format("%s : %.2f", family, ratio))
					end
				end
			end
			assert(#problems == 0, table.concat(problems, " ; "))
		end)

		it("reprend les valeurs du plan directeur", function()
			expect(table.concat(Palette.day.paper, ",")).to.equal("244,237,222")
			expect(table.concat(Palette.night.paper, ",")).to.equal("28,23,19")
			expect(table.concat(Palette.day.inkSoft, ",")).to.equal("104,88,70")
			expect(table.concat(Palette.rarity.rare.day, ",")).to.equal("38,92,168")
			expect(table.concat(Palette.gold.core, ",")).to.equal("240,190,72")
		end)
	end)

	describe("Palette : raretés et or", function()
		it("chaque rareté a sa propre forme de cadre", function()
			local seen = {}
			for _, id in Palette.rarityOrder do
				local shape = Palette.rarity[id].shape
				expect(type(shape)).to.equal("string")
				expect(seen[shape]).to.equal(nil)
				seen[shape] = id
			end
		end)

		it("le jour et la nuit ont les mêmes noms d'usage", function()
			for name in Palette.day do
				assert(Palette.night[name] ~= nil, name .. " manque dans night")
			end
		end)

		it("chaque couleur est un triplet de 0 à 255", function()
			local function check(path: string, node: any)
				if type(node) ~= "table" then
					return
				end
				if type(node[1]) == "number" then
					assert(#node == 3, path .. " n'est pas un triplet")
					for _, value in node do
						assert(
							value >= 0 and value <= 255 and value == math.floor(value),
							path .. " hors de 0 à 255"
						)
					end
					return
				end
				for key, child in node do
					check(path .. "." .. tostring(key), child)
				end
			end
			for name, node in Palette do
				if name ~= "pairs" and name ~= "rarityOrder" then
					check(name, node)
				end
			end
		end)
	end)

	describe("Palette : aucune couleur en direct", function()
		it("reconnaît une couleur écrite en chiffres, et laisse passer une conversion", function()
			expect(#literalColors("x = Color3.fromRGB(12, 3, 4)")).to.equal(1)
			expect(#literalColors("x = Color3.new(0, 0, 0)")).to.equal(1)
			expect(#literalColors("x = Color3.new()")).to.equal(1)
			expect(#literalColors('x = Color3.fromHex("#fff")')).to.equal(1)
			expect(#literalColors("x = Color3.fromRGB(t[1], t[2], t[3])")).to.equal(0)
			expect(#literalColors("x = 1 -- Color3.fromRGB(1, 2, 3)")).to.equal(0)
		end)

		it("aucune page de src/client/ui n'écrit une couleur en chiffres", function()
			if game ~= nil then
				return -- Studio ne lit pas les fichiers : ce contrôle se fait avec Lune.
			end
			local fs = require("@lune/fs")
			local files = {}
			luaFiles(fs, UI, "", files)
			expect(#files > 40).to.equal(true)
			local problems = {}
			for _, file in files do
				if EXCEPTIONS[file] == nil then
					for _, line in literalColors(fs.readFile(UI .. "/" .. file)) do
						table.insert(problems, file .. ":" .. line)
					end
				end
			end
			assert(#problems == 0, "couleurs en direct : " .. table.concat(problems, ", "))
		end)

		it("chaque exception existe encore et a encore une couleur en direct", function()
			if game ~= nil then
				return
			end
			local fs = require("@lune/fs")
			for file, reason in EXCEPTIONS do
				expect(#reason > 10).to.equal(true)
				local path = UI .. "/" .. file
				if fs.isFile(path) and file ~= "DialoguePanel.lua" then
					assert(
						#literalColors(fs.readFile(path)) > 0,
						file .. " n'a plus besoin d'exception"
					)
				end
			end
		end)
	end)
end
