-- Confort de lecture : réglage par défaut sans effet, trois palettes distinguables et lisibles, tailles de texte.
local Loader = require("./support/Loader")

local Accessibility = Loader.load("logic", "Accessibility")
local AccessibilityData = Loader.load("data", "AccessibilityData")
local ConfortLecture = Loader.load("logic", "ConfortLecture")

local MODES = { "protanopia", "deuteranopia", "tritanopia" }
-- Fonds les plus durs de chaque famille (Palette.day.paperDeep et Palette.night.paperDeep).
local PAPER, NIGHT = { 233, 223, 203 }, { 46, 38, 31 }
-- Couleurs de nuit gardées : le commun est le gris des textes doux, le légendaire est l'or vivant.
local NIGHT_KEPT = { commun = { 190, 186, 178 }, legendaire = { 240, 190, 72 } }

local function luminance(color)
	local function channel(value)
		local c = value / 255
		return if c <= 0.03928 then c / 12.92 else ((c + 0.055) / 1.055) ^ 2.4
	end
	return 0.2126 * channel(color[1]) + 0.7152 * channel(color[2]) + 0.0722 * channel(color[3])
end

local function contrast(a, b)
	local la, lb = luminance(a), luminance(b)
	return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05)
end

local function groups(mode)
	local entry = ConfortLecture.colors[mode]
	local nightRarity = table.clone(entry.night.rarity)
	for id, color in NIGHT_KEPT do
		nightRarity[id] = color
	end
	return {
		{ entry.day.rarity, PAPER, 4 },
		{ entry.day.status, PAPER, 3 },
		{ nightRarity, NIGHT, 4 },
		{ entry.night.status, NIGHT, 3 },
	}
end

local function list(colors)
	local out = {}
	for _, color in colors do
		table.insert(out, color)
	end
	return out
end

return function()
	describe("ConfortLecture : réglages par défaut", function()
		it("ne remplace aucune couleur et n'ajoute aucun signe", function()
			local defaults = AccessibilityData.defaults
			expect(ConfortLecture.colors[defaults.colorblind]).never.to.be.ok()
			for _, kind in { "physical", "critical", "taken", "heal" } do
				expect(ConfortLecture.damageColor("none", kind)).never.to.be.ok()
				expect(ConfortLecture.damagePrefix("none", kind)).to.equal("")
			end
		end)

		it("rend la taille de texte telle quelle", function()
			for base = 8, 60 do
				expect(ConfortLecture.textSize(base, AccessibilityData.defaults.textScale)).to.equal(
					base
				)
			end
		end)
	end)

	describe("ConfortLecture : palettes", function()
		it("distingue chaque groupe, avec et sans la simulation du mode", function()
			for _, mode in MODES do
				for _, group in groups(mode) do
					local colors = list(group[1])
					expect(#colors).to.equal(group[3])
					expect(Accessibility.minDistance(colors, mode)).to.be.greaterThan(
						AccessibilityData.minDeltaE
					)
					expect(Accessibility.minDistance(colors, "none")).to.be.greaterThan(
						AccessibilityData.minDeltaE
					)
				end
			end
		end)

		it("reste lisible en texte sur le fond où la couleur se pose", function()
			for _, mode in MODES do
				for _, group in groups(mode) do
					for _, color in group[1] do
						expect(contrast(color, group[2])).to.be.greaterThan(4.5)
					end
				end
			end
		end)

		it("donne trois jeux différents", function()
			local seen = {}
			for _, mode in MODES do
				local key = table.concat(ConfortLecture.colors[mode].day.status.good, ",")
				expect(seen[key]).never.to.be.ok()
				seen[key] = true
			end
		end)
	end)

	describe("ConfortLecture : dégâts", function()
		it("écrit un signe en plus de la couleur", function()
			for _, mode in MODES do
				expect(ConfortLecture.damagePrefix(mode, "taken")).to.equal("-")
				expect(ConfortLecture.damagePrefix(mode, "heal")).to.equal("+")
				expect(ConfortLecture.damageColor(mode, "taken")).to.be.ok()
				expect(ConfortLecture.damageColor(mode, "physical")).never.to.be.ok()
			end
		end)
	end)

	describe("ConfortLecture : tailles de texte", function()
		it("suit l'échelle choisie", function()
			expect(ConfortLecture.textSize(20, 1.3)).to.equal(26)
			expect(ConfortLecture.textSize(20, 1.15)).to.equal(23)
			expect(ConfortLecture.textSize(20, 0.9)).to.equal(18)
		end)

		it("n'agrandit pas un grand titre", function()
			expect(ConfortLecture.textSize(36, 1.3)).to.equal(40)
			expect(ConfortLecture.textSize(90, 1.3)).to.equal(90)
		end)

		it("ne descend pas sous 12 points en réduisant", function()
			expect(ConfortLecture.textSize(13, 0.9)).to.equal(12)
			expect(ConfortLecture.textSize(10, 0.9)).to.equal(10)
		end)
	end)
end
