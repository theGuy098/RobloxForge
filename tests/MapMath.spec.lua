--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local MapMath = Loader.load("logic", "MapMath")
local ContinentData = Loader.load("data", "ContinentData")

local function near(a, b, eps)
	return math.abs(a - b) <= (eps or 1e-6)
end

return function()
	describe("conversions monde <-> carte", function()
		it("place le centre de la fenêtre au milieu de l'image", function()
			local px, py = MapMath.worldToPixel(500, -300, 500, -300, 4000, 256)
			expect(near(px, 128)).to.equal(true)
			expect(near(py, 128)).to.equal(true)
		end)

		it("met le nord (-Z) en haut et l'ouest (-X) à gauche", function()
			local px, py = MapMath.worldToPixel(-2000, -2000, 0, 0, 4000, 100)
			expect(near(px, 0)).to.equal(true)
			expect(near(py, 0)).to.equal(true)
			local qx, qy = MapMath.worldToPixel(2000, 2000, 0, 0, 4000, 100)
			expect(near(qx, 100)).to.equal(true)
			expect(near(qy, 100)).to.equal(true)
		end)

		it("est réversible", function()
			for _, p in { { 1234, -5678 }, { -60000, 60000 }, { 0, 0 } } do
				local px, py = MapMath.worldToPixel(p[1], p[2], 100, -200, 132000, 1024)
				local x, z = MapMath.pixelToWorld(px, py, 100, -200, 132000, 1024)
				expect(near(x, p[1], 1e-6 * 132000)).to.equal(true)
				expect(near(z, p[2], 1e-6 * 132000)).to.equal(true)
			end
		end)

		it("convertit l'écran en monde et retour", function()
			local view = { w = 800, h = 600, cx = 1000, cz = -2000, s = 0.05 }
			local x, z = MapMath.screenToWorld(view, 400, 300)
			expect(near(x, 1000)).to.equal(true)
			expect(near(z, -2000)).to.equal(true)
			local sx, sy = MapMath.worldToScreen(view, 1000 + 100, -2000 + 100)
			expect(near(sx, 405)).to.equal(true)
			expect(near(sy, 305)).to.equal(true)
		end)
	end)

	describe("zoom et déplacement", function()
		it("borne le centre selon le zoom", function()
			expect(MapMath.clampCenter(99999, 66000, 1)).to.equal(0)
			expect(near(MapMath.clampCenter(99999, 66000, 2), 33000)).to.equal(true)
			expect(near(MapMath.clampCenter(-99999, 66000, 4), -49500)).to.equal(true)
		end)

		it("zoome à la molette sans dépasser les bornes", function()
			expect(MapMath.wheelZoom(1, 1, 1, 8) > 1).to.equal(true)
			expect(MapMath.wheelZoom(1, -1, 1, 8)).to.equal(1)
			expect(MapMath.wheelZoom(8, 1, 1, 8)).to.equal(8)
		end)

		it("zoome au pincement", function()
			expect(near(MapMath.pinchZoom(2, 1, 1.5, 1, 8), 3)).to.equal(true)
			expect(MapMath.pinchZoom(2, 0, 1.5, 1, 8)).to.equal(2)
			expect(MapMath.pinchZoom(7, 1, 3, 1, 8)).to.equal(8)
		end)
	end)

	describe("lieu sous le pixel", function()
		local places = {
			{ id = "a", x = 0, z = 0 },
			{ id = "b", x = 1000, z = 0 },
		}
		local view = { w = 800, h = 800, cx = 0, cz = 0, s = 0.1 }

		it("trouve l'icône au centre", function()
			local place = MapMath.placeAtPixel(places, view, 400, 400, nil)
			expect(place.id).to.equal("a")
		end)

		it("accorde au moins 28 pixels de zone cliquable", function()
			local ax = MapMath.placeAtPixel(places, view, 400 + 14, 400 - 14, nil)
			expect(ax.id).to.equal("a")
			local none = MapMath.placeAtPixel(places, view, 400 + 15, 400, nil)
			expect(none).to.equal(nil)
		end)

		it("trouve le lieu par son libellé, même étroit", function()
			local boxes = { a = { w = 10, h = 12, dy = 12 } }
			local place = MapMath.placeAtPixel(places, view, 400, 400 + 12 + 20, boxes)
			expect(place.id).to.equal("a")
			local out = MapMath.placeAtPixel(places, view, 400, 400 + 12 + 29, boxes)
			expect(out).to.equal(nil)
		end)

		it("accorde 44 pixels de zone cliquable au tactile", function()
			-- 21 px du centre : hors de la zone souris (14 px), dans la zone tactile (22 px).
			expect(MapMath.placeAtPixel(places, view, 400 + 21, 400, nil)).to.equal(nil)
			local touched =
				MapMath.placeAtPixel(places, view, 400 + 21, 400, nil, MapMath.TOUCH_HIT)
			expect(touched.id).to.equal("a")
			expect(MapMath.hitSize(10, MapMath.TOUCH_HIT)).to.equal(44)
		end)

		it("ne renvoie rien loin de tout lieu", function()
			local place, d = MapMath.placeAtPixel(places, view, 10, 10, nil)
			expect(place).to.equal(nil)
			expect(d).to.equal(math.huge)
		end)

		it("suit le déplacement de la vue", function()
			local moved = { w = 800, h = 800, cx = 1000, cz = 0, s = 0.1 }
			local place = MapMath.placeAtPixel(places, moved, 400, 400, nil)
			expect(place.id).to.equal("b")
		end)

		it("trouve le plus proche en distance monde", function()
			local best, d = MapMath.nearest(places, 900, 10)
			expect(best.id).to.equal("b")
			expect(d < 101).to.equal(true)
		end)

		it("retrouve toutes les villes du continent", function()
			local view2 = { w = 1000, h = 1000, cx = 0, cz = 0, s = 1000 / 132000 }
			for _, city in ContinentData.cities do
				local sx, sy = MapMath.worldToScreen(view2, city.x, city.z)
				local found = MapMath.placeAtPixel(ContinentData.cities, view2, sx, sy, nil)
				expect(found ~= nil).to.equal(true)
			end
		end)
	end)

	describe("rendu", function()
		it("hash : déterministe et dans [0, 1[", function()
			for i = 1, 200 do
				local v = MapMath.hash(i, i * 3, 7)
				expect(v >= 0 and v < 1).to.equal(true)
				expect(MapMath.hash(i, i * 3, 7)).to.equal(v)
			end
			expect(MapMath.hash(1, 2, 3) ~= MapMath.hash(2, 1, 3)).to.equal(true)
		end)

		it("ombrage : clair face à la lumière (nord-ouest), sombre à l'opposé", function()
			-- terrain qui monte vers le sud-est : pente tournée vers le nord-ouest, éclairée
			local lit = MapMath.hillshade(0, 100, 0, 100, 100)
			local dark = MapMath.hillshade(100, 0, 100, 0, 100)
			expect(lit > 1).to.equal(true)
			expect(dark < 1).to.equal(true)
			expect(MapMath.hillshade(5, 5, 5, 5, 100)).to.equal(1)
		end)

		it("ombrage : reste borné", function()
			expect(MapMath.hillshade(0, 1e6, 0, 1e6, 1)).to.equal(1.4)
			expect(MapMath.hillshade(1e6, 0, 1e6, 0, 1)).to.equal(0.55)
		end)

		it("couleur du sol : palette du jeu adoucie, valeurs valides", function()
			local palette = { Grass = { 134, 190, 96 } }
			local c = MapMath.terrainColor("Grass", 20, 1, palette)
			for i = 1, 3 do
				expect(c[i] >= 0 and c[i] <= 255).to.equal(true)
			end
			-- plus proche du parchemin que la couleur d'origine
			expect(math.abs(c[1] - 233) < math.abs(134 - 233)).to.equal(true)
			-- matériau inconnu : gris, pas d'erreur
			expect(MapMath.terrainColor("Inconnu", 0, 1, palette)[1] > 0).to.equal(true)
			expect(MapMath.terrainColor("Basalt", 0, 1, palette)[1] > 0).to.equal(true)
		end)

		it("eau : plus sombre au large", function()
			local shallow = MapMath.waterColor(0, { 70, 196, 202 })
			local deep = MapMath.waterColor(1, { 70, 196, 202 })
			expect(deep[1] + deep[2] + deep[3] < shallow[1] + shallow[2] + shallow[3]).to.equal(
				true
			)
		end)

		it("pointillé : alterne trait et vide", function()
			expect(MapMath.dashOn(0, 3, 2)).to.equal(true)
			expect(MapMath.dashOn(2.9, 3, 2)).to.equal(true)
			expect(MapMath.dashOn(3, 3, 2)).to.equal(false)
			expect(MapMath.dashOn(5, 3, 2)).to.equal(true)
		end)

		it("niveau de la mer et pleine mer", function()
			expect(MapMath.isWater(-1)).to.equal(true)
			expect(MapMath.isWater(0)).to.equal(false)
			expect(MapMath.isOpenSea(70000, 0, 60000, 3000)).to.equal(true)
			expect(MapMath.isOpenSea(0, 0, 60000, 3000)).to.equal(false)
		end)

		it("longueur d'une ligne brisée", function()
			expect(near(MapMath.polylineLength({ { 0, 0 }, { 3, 4 }, { 3, 14 } }), 15)).to.equal(
				true
			)
		end)

		it("met un identifiant en forme", function()
			expect(MapMath.prettify("sylve_grise")).to.equal("Sylve Grise")
		end)

		it("zone cliquable : jamais sous 28 pixels", function()
			expect(MapMath.hitSize(10)).to.equal(28)
			expect(MapMath.hitSize(90)).to.equal(90)
		end)
	end)
end
