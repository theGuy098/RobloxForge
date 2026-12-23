--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Data = Loader.load("data", "LightShaftsData")
local Logic = Loader.load("logic", "LightShafts")
local QualityPresets = Loader.load("data", "QualityPresets")

-- Plafond de Beam du palier bas demandé par la consigne.
local LOW_TIER_BEAM_CAP = 20

local function tree(key, x, z, height)
	return { key = key, x = x, y = 10, z = z, height = height or 16 }
end

-- Petite forêt : cinq grands arbres espacés de 12 studs.
local function forest()
	return {
		tree("a", 0, 0),
		tree("b", 12, 0),
		tree("c", 0, 12),
		tree("d", 12, 12),
		tree("e", 24, 6),
	}
end

local function near(a, b, tolerance)
	return math.abs(a - b) <= (tolerance or 1e-6)
end

return function()
	describe("paliers et budget", function()
		it("couvre chaque préréglage de qualité", function()
			for _, id in QualityPresets.order do
				expect(Data.tiers[id] ~= nil).to.equal(true)
			end
		end)

		it("ne pose aucun rayon au palier le plus bas", function()
			expect(Logic.beamCount(Logic.tier("tres_bas"))).to.equal(0)
		end)

		it("reste sous 20 Beam au palier bas et croît avec la qualité", function()
			expect(Logic.beamCount(Logic.tier("bas")) <= LOW_TIER_BEAM_CAP).to.equal(true)
			expect(Logic.beamCount(Logic.tier("moyen")) >= Logic.beamCount(Logic.tier("bas"))).to.equal(
				true
			)
			expect(Logic.beamCount(Logic.tier("haut")) >= Logic.beamCount(Logic.tier("moyen"))).to.equal(
				true
			)
		end)

		it("compte deux Beam par rayon (cœur et halo) avec la texture dessinée", function()
			for _, id in QualityPresets.order do
				local tier = Logic.tier(id)
				expect(Logic.beamCount(tier, true)).to.equal(tier.shafts * #Data.texturedLayers)
				expect(Logic.beamCount(tier, false)).to.equal(tier.shafts * #Data.layers)
			end
			expect(#Logic.layers(true)).to.equal(2)
			expect(Logic.beamCount(Logic.tier("bas"), true) <= LOW_TIER_BEAM_CAP).to.equal(true)
		end)

		it("n'accepte qu'un identifiant de texture bien formé, ou vide", function()
			local VfxTexture = Loader.load("logic", "VfxTexture")
			for _, id in { Data.TEXTURE_A, Data.TEXTURE_B } do
				expect(id == "" or VfxTexture.isValidId(id)).to.equal(true)
			end
		end)

		it("retombe sur le palier par défaut pour un préréglage inconnu", function()
			expect(Logic.tier("inconnu")).to.equal(Data.tiers[Data.DEFAULT_TIER])
			expect(Logic.tier(nil)).to.equal(Data.tiers[Data.DEFAULT_TIER])
		end)
	end)

	describe("soleil", function()
		it("calcule la hauteur depuis la direction", function()
			expect(near(Logic.elevation({ x = 1, y = 0, z = 0 }), 0)).to.equal(true)
			expect(near(Logic.elevation({ x = 0, y = 1, z = 0 }), 90)).to.equal(true)
			expect(near(Logic.elevation({ x = 3, y = -3, z = 0 }), -45, 1e-6)).to.equal(true)
		end)

		it("éteint les rayons la nuit", function()
			expect(Logic.sunStrength(-10)).to.equal(0)
			expect(Logic.sunStrength(-2)).to.equal(0)
		end)

		it("favorise l'aube et le couchant sur midi", function()
			local dawn = Logic.sunStrength(8)
			local noon = Logic.sunStrength(70)
			expect(dawn > 0.9).to.equal(true)
			expect(noon < 0.15).to.equal(true)
			expect(dawn > noon * 5).to.equal(true)
		end)

		it("reste entre 0 et 1 quelle que soit la hauteur", function()
			for elevation = -90, 90, 5 do
				local value = Logic.sunStrength(elevation)
				expect(value >= 0 and value <= 1).to.equal(true)
			end
		end)

		it("réchauffe la teinte quand le soleil est bas", function()
			local low = Logic.sunColor(2)
			local high = Logic.sunColor(80)
			expect(low[3] < high[3]).to.equal(true)
			for _, channel in Logic.sunColor(-20) do
				expect(channel >= 0 and channel <= 255).to.equal(true)
			end
		end)
	end)

	describe("teinte et couvert", function()
		it("est plus dorée le matin que le soir", function()
			expect(Logic.sunColor(7, true)[2] > Logic.sunColor(7, false)[2]).to.equal(true)
		end)

		it("mesure le couvert : 0 en plaine, 1 en sous-bois dense", function()
			expect(Logic.forestCover({}, 0, 0)).to.equal(0)
			expect(Logic.forestCover({ tree("a", 5, 5) }, 0, 0)).to.equal(0)
			local dense = {}
			for i = 1, Data.FOREST_FULL do
				table.insert(dense, tree("t" .. i, i * 2, 0))
			end
			expect(Logic.forestCover(dense, 0, 0)).to.equal(1)
			expect(Logic.forestCover(dense, 500, 0)).to.equal(0)
		end)
	end)

	describe("trouées", function()
		it("trouve une trouée entre deux troncs d'une forêt", function()
			local found = Logic.candidates(forest(), {})
			expect(#found > 0).to.equal(true)
			for _, candidate in found do
				expect(candidate.canopy > candidate.y).to.equal(true)
			end
		end)

		it("ignore l'arbre isolé et le petit arbre", function()
			expect(#Logic.candidates({ tree("a", 0, 0), tree("b", 12, 0) }, {})).to.equal(0)
			local small = forest()
			for _, t in small do
				t.height = Data.MIN_TREE_HEIGHT - 1
			end
			expect(#Logic.candidates(small, {})).to.equal(0)
		end)

		it("ne pose rien dans une ville ni à sa lisière", function()
			local city = { { id = "ville", x = 6, z = 6, radius = 20 } }
			expect(#Logic.candidates(forest(), city)).to.equal(0)
			local far = { { id = "ville", x = 600, z = 6, radius = 20 } }
			expect(#Logic.candidates(forest(), far) > 0).to.equal(true)
		end)

		it("ne dépend pas de l'ordre des arbres", function()
			local ids = function(list)
				local out = {}
				for _, c in list do
					table.insert(out, c.id)
				end
				table.sort(out)
				return table.concat(out, ",")
			end
			local reversed = {}
			local source = forest()
			for i = #source, 1, -1 do
				table.insert(reversed, source[i])
			end
			expect(ids(Logic.candidates(forest(), {}))).to.equal(
				ids(Logic.candidates(reversed, {}))
			)
		end)

		it("ne propose pas deux fois la même paire", function()
			local seen = {}
			for _, candidate in Logic.candidates(forest(), {}) do
				expect(seen[candidate.id]).to.equal(nil)
				seen[candidate.id] = true
			end
		end)
	end)

	describe("sélection", function()
		local function many()
			local list = {}
			for i = 1, 30 do
				table.insert(list, {
					id = "t" .. i,
					x = i * 2,
					y = 0,
					z = 0,
					canopy = 16,
					seed = i,
				})
			end
			return list
		end

		it("respecte le plafond", function()
			expect(#Logic.select(many(), 0, 0, 5, nil)).to.equal(5)
			expect(#Logic.select(many(), 0, 0, 0, nil)).to.equal(0)
		end)

		it("écarte ce qui est au-delà de la portée", function()
			local far = { { id = "loin", x = 500, y = 0, z = 0, canopy = 16, seed = 1 } }
			expect(#Logic.select(far, 0, 0, 5, nil)).to.equal(0)
		end)

		it("garde un rayon déjà posé grâce au bonus", function()
			local list = {
				{ id = "p", x = 20, y = 0, z = 0, canopy = 16, seed = 1 },
				{ id = "q", x = Data.PREFERRED_DISTANCE, y = 0, z = 0, canopy = 16, seed = 2 },
			}
			expect(Logic.select(list, 0, 0, 1, nil)[1].id).to.equal("q")
			expect(Logic.select(list, 0, 0, 1, { p = true })[1].id).to.equal("p")
		end)

		it("préfère, à distance égale, la trouée du côté du soleil", function()
			local list = {
				{ id = "a", x = 60, y = 0, z = 0, canopy = 16, seed = 1 },
				{ id = "b", x = -60, y = 0, z = 0, canopy = 16, seed = 2 },
			}
			local sun = { x = -1, y = 0.1, z = 0 }
			expect(Logic.select(list, 0, 0, 1, nil, sun)[1].id).to.equal("b")
		end)

		it("est déterministe", function()
			local a = Logic.select(many(), 0, 0, 7, nil)
			local b = Logic.select(many(), 0, 0, 7, nil)
			for i = 1, #a do
				expect(a[i].id).to.equal(b[i].id)
			end
		end)
	end)

	describe("géométrie", function()
		local candidate = { id = "x", x = 10, y = 5, z = -4, canopy = 25, seed = 3 }

		it("aligne le rayon sur la direction du soleil", function()
			local sun = { x = -0.6, y = 0.64, z = 0.48 }
			local base, top = Logic.geometry(candidate, sun)
			local dx, dy, dz = top.x - base.x, top.y - base.y, top.z - base.z
			local length = math.sqrt(dx * dx + dy * dy + dz * dz)
			expect(near(dx / length, sun.x, 1e-6)).to.equal(true)
			expect(near(dy / length, sun.y, 1e-6)).to.equal(true)
			expect(near(dz / length, sun.z, 1e-6)).to.equal(true)
		end)

		it("garde le rayon au-dessus du sol et dans sa longueur maximale", function()
			local suns =
				{ { x = 1, y = 0.01, z = 0 }, { x = 0, y = 1, z = 0 }, { x = 0, y = 0, z = 0 } }
			for _, sun in suns do
				local base, top = Logic.geometry(candidate, sun)
				expect(base.y >= candidate.y - 1e-6).to.equal(true)
				local length =
					math.sqrt((top.x - base.x) ^ 2 + (top.y - base.y) ^ 2 + (top.z - base.z) ^ 2)
				expect(length <= Data.UP_LENGTH + Data.DOWN_MAX + 1e-6).to.equal(true)
				expect(length >= Data.UP_LENGTH - 1e-6).to.equal(true)
			end
		end)

		it("passe par la trouée à mi-couvert, en diagonale à soleil bas", function()
			local base, top = Logic.geometry(candidate, { x = 0.95, y = 0.15, z = 0.27 })
			-- Le centre de la trouée (x, z) est entre le pied et le haut.
			expect(
				math.min(base.x, top.x) <= candidate.x and candidate.x <= math.max(base.x, top.x)
			).to.equal(true)
			expect(top.y > base.y).to.equal(true)
		end)

		it("garde une pente visible quand le soleil touche l'horizon", function()
			local base, top = Logic.geometry(candidate, { x = -0.97, y = 0.02, z = 0.24 })
			local rise = top.y - base.y
			local run = math.sqrt((top.x - base.x) ^ 2 + (top.z - base.z) ^ 2)
			expect(near(math.deg(math.atan(rise / run)), Data.MIN_SLOPE, 1e-6)).to.equal(true)
			-- Il descend bien à l'opposé du soleil.
			expect(base.x > top.x).to.equal(true)
		end)

		it("garde assez de segments pour que le fondu des deux bouts ne l'efface pas", function()
			expect(Data.SEGMENTS >= 8).to.equal(true)
			expect(Data.profile[1][2]).to.equal(0)
			expect(Data.profile[#Data.profile][2]).to.equal(0)
		end)

		it("mesure la distance à un segment", function()
			local a, b = { x = 0, y = 0, z = 0 }, { x = 10, y = 0, z = 0 }
			expect(near(Logic.distanceToSegment({ x = 5, y = 3, z = 0 }, a, b), 3)).to.equal(true)
			expect(near(Logic.distanceToSegment({ x = -4, y = 3, z = 0 }, a, b), 5)).to.equal(true)
			expect(near(Logic.distanceToSegment({ x = 2, y = 0, z = 0 }, a, a), 2)).to.equal(true)
		end)
	end)

	describe("fondu et respiration", function()
		it("efface le rayon quand la caméra y entre, le rend en s'éloignant", function()
			expect(Logic.distanceFade(0, 20)).to.equal(0)
			expect(Logic.distanceFade(Data.NEAR_FADE_END, 20)).to.equal(0)
			expect(Logic.distanceFade(Data.NEAR_FADE_START, 20)).to.equal(1)
			local mid = Logic.distanceFade((Data.NEAR_FADE_END + Data.NEAR_FADE_START) / 2, 20)
			expect(mid > 0 and mid < 1).to.equal(true)
		end)

		it("efface le rayon lointain", function()
			expect(Logic.distanceFade(Data.NEAR_FADE_START, Data.FAR_FADE_START)).to.equal(1)
			expect(Logic.distanceFade(Data.NEAR_FADE_START, Data.FAR_FADE_END)).to.equal(0)
		end)

		it("respire doucement entre deux bornes", function()
			local low, high = math.huge, -math.huge
			for t = 0, 120, 0.5 do
				local value = Logic.breath(t, 17, false)
				low = math.min(low, value)
				high = math.max(high, value)
			end
			expect(high <= 1 + 1e-9).to.equal(true)
			expect(low >= 1 - Data.BREATH_DEPTH - 1e-9).to.equal(true)
			expect(high - low > Data.BREATH_DEPTH * 0.8).to.equal(true)
		end)

		it("reste fixe sous « réduire les mouvements »", function()
			for t = 0, 60, 7 do
				expect(Logic.breath(t, 17, true)).to.equal(Data.BREATH_CALM)
			end
		end)

		it("garde l'opacité discrète et nulle la nuit ou dans le rayon", function()
			for layer = 1, #Data.layers do
				expect(Logic.alpha(1, 1, 1, Data.layers[layer]) <= 0.25).to.equal(true)
				expect(Logic.alpha(0, 1, 1, Data.layers[layer])).to.equal(0)
				expect(Logic.alpha(1, 1, 0, Data.layers[layer])).to.equal(0)
			end
			expect(Logic.alpha(5, 5, 5, Data.layers[1])).to.equal(Data.layers[1].alpha)
			expect(Logic.alpha(1, 1, 1, nil)).to.equal(0)
		end)
	end)
end
