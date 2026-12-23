--!nocheck
-- Palette de l'interface : contrastes du plan (§20.2) et interdiction des couleurs écrites en direct.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local UiPalette = Loader.load("logic", "UiPalette")

local MINIMUM = 4.5

-- Fichiers d'interface où une couleur peut rester écrite, avec la raison.
local ALLOWED = {
	["Theme.lua"] = "lit la palette",
	["TouchMode.lua"] = "convertit un triplet de HudLayout",
	-- Scènes 3D et lumières : ce ne sont pas des couleurs d'interface.
	["MenuScene.lua"] = "décor 3D de l'accueil",
	["MenuLighting.lua"] = "lumières de l'accueil",
	["MenuCharacter.lua"] = "personnage de l'accueil",
	["Cinematic.lua"] = "scène du premier slime",
	["MapRender.lua"] = "pixels calculés de la carte",
	-- Teintes des matières dessinées (bois, fer, herbe).
	["ItemIcon.lua"] = "pictogrammes des matériaux",
	["DiagnosticOverlay.lua"] = "outil interne",
	-- Confié à l'agent « histoire » pendant la refonte.
	["DialoguePanel.lua"] = "hors du chantier interface",
}

return function()
	-- `expect` n'existe que dans l'environnement du test.
	local function atLeast(label, color, background)
		local ratio = UiPalette.contrast(color, background)
		expect(`{label} {ratio >= MINIMUM}`).to.equal(`{label} true`)
	end

	describe("palette de l'interface", function()
		it("calcule le contraste WCAG", function()
			expect(math.abs(UiPalette.contrast({ 0, 0, 0 }, { 255, 255, 255 }) - 21) < 0.01).to.equal(
				true
			)
			expect(UiPalette.contrast({ 80, 80, 80 }, { 80, 80, 80 })).to.equal(1)
		end)

		it("garde chaque texte lisible sur les trois ivoires", function()
			for _, paper in { "paper", "paperShade", "paperLight" } do
				for name, color in UiPalette.day do
					atLeast(paper .. " " .. name, color, UiPalette[paper])
				end
				for name, color in UiPalette.rarityDay do
					atLeast(paper .. " " .. name, color, UiPalette[paper])
				end
			end
		end)

		it("garde chaque texte lisible sur la nuit", function()
			for name, color in UiPalette.dark do
				atLeast("nuit " .. name, color, UiPalette.night)
			end
			for name, color in UiPalette.rarityNight do
				atLeast("nuit " .. name, color, UiPalette.night)
			end
		end)

		it("retrouve les contrastes écrits dans le plan", function()
			local expected = {
				{ UiPalette.day.text, 13.5 },
				{ UiPalette.day.soft, 5.9 },
				{ UiPalette.day.good, 5.6 },
				{ UiPalette.day.bad, 6.1 },
				{ UiPalette.day.warn, 5.3 },
				{ UiPalette.rarityDay.rare, 5.7 },
				{ UiPalette.rarityDay.epique, 5.9 },
			}
			for index, entry in expected do
				local gap = math.abs(UiPalette.contrast(entry[1], UiPalette.paper) - entry[2])
				expect(`{index} {gap < 0.1}`).to.equal(`{index} true`)
			end
		end)

		it("garde le texte lisible sur les boutons, les jauges et l'or", function()
			for _, name in { "text", "soft", "good", "bad", "warn" } do
				local fill = UiPalette.day[name]
				atLeast("bouton " .. name, UiPalette.textOn(fill), fill)
			end
			atLeast("vie", UiPalette.dark.text, UiPalette.life)
			atLeast("énergie", UiPalette.dark.text, UiPalette.energy)
			atLeast("légendaire", UiPalette.day.text, UiPalette.goldAlive)
			atLeast("filet", UiPalette.textOn(UiPalette.filet), UiPalette.filet)
		end)

		it("sépare l'or mat de l'or vivant", function()
			expect(
				UiPalette.luminance(UiPalette.goldAlive) - UiPalette.luminance(UiPalette.filet)
					> 0.1
			).to.equal(true)
		end)
	end)

	-- Lecture des sources : sous Lune seulement.
	if game ~= nil then
		return
	end
	local fs = (require :: any)("@lune/fs")
	local function scan(folder, found)
		for _, name in fs.readDir(folder) do
			local path = folder .. "/" .. name
			if fs.isDir(path) then
				scan(path, found)
			elseif ALLOWED[name] == nil and string.sub(name, -4) == ".lua" then
				local line = 0
				for text in string.gmatch(fs.readFile(path) .. "\n", "(.-)\n") do
					line += 1
					local code = string.match(text, "^(.-)%-%-") or text
					if
						string.find(code, "Color3%.fromRGB%(%s*%d")
						or string.find(code, "Color3%.fromRGB%(%s*$")
						or string.find(code, "Color3%.new%(")
						or string.find(code, "Color3%.fromHex")
						or string.find(code, "Color3%.fromHSV")
						or string.find(code, "BrickColor")
					then
						table.insert(found, `{path}:{line}`)
					end
				end
			end
		end
	end

	describe("couleurs écrites en direct", function()
		it("n'en laisse aucune dans src/client/ui (hors scènes 3D)", function()
			local found = {}
			scan("src/client/ui", found)
			table.sort(found)
			expect(table.concat(found, "\n")).to.equal("")
		end)
	end)
end
