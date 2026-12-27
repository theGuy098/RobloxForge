--!nocheck
-- Lecture du continent dessiné : villes à leur altitude, rivières sous leurs berges, bords en mer.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CarteRelief = Loader.load("logic", "CarteRelief")
local Carte = Loader.load("data", "carte")

-- docs/refonte/donnees/carte_orrevane.json : x, z, altitude annoncée.
local TOWNS = {
	{ "aureval", -1000, -1000, 117 },
	{ "val_d_aube", -250, 7150, 71 },
	{ "brechemoulin", -2950, 5050, 73 },
	{ "hautepine", -1000, -10750, 41 },
	{ "port_de_mareval", -27450, 1000, 56 },
	{ "anse_aux_mouettes", -25300, 11950, 3 },
	{ "croquevase", 17250, 16600, 27 },
	{ "selvent", -15000, 11750, 29 },
	{ "cantelame", -1500, 20300, 34 },
	{ "vigile_sur_neige", 5850, -21900, 99 },
	{ "feuillancre", 24700, -8250, 12 },
	{ "cruxmont", 16700, -4850, 404 },
	{ "brasillon", 13700, 8350, 618 },
	{ "dernier_feu", -9650, -9150, 83 },
}
-- Une case de la grille fait 64,5 studs : l'altitude annoncée était celle d'une case voisine.
local TOLERANCE = 12

return function()
	local reader = CarteRelief.new(Carte)

	describe("CarteRelief", function()
		it("place les 14 villes à leur altitude, au sec, dans un biome", function()
			for _, town in TOWNS do
				local h, water = reader.sample(town[2], town[3])
				-- L'altitude se juge sur la carte ; les bosses fines s'y ajoutent, sans dépasser 10 studs ici.
				local drawn = reader.raw(town[2], town[3])
				expect(math.abs(h - drawn) < 10).to.equal(true)
				if math.abs(drawn - town[4]) > TOLERANCE or water ~= nil then
					error(`{town[1]} : {h} au lieu de {town[4]}, eau {water}`)
				end
				expect(reader.biome(town[2], town[3])).to.be.ok()
			end
		end)

		it("respecte le Lac Miroir agrandi, son île et les deux cols", function()
			local lake
			for _, l in Carte.eaux.lacs do
				lake = if l.id == "lac_miroir" then l else lake
			end
			expect(lake.r).to.equal(2400)
			for _, p in { { -4500, -6500 }, { -6500, -6500 }, { -4500, -8600 } } do
				local _, water, kind = reader.sample(p[1], p[2])
				expect(water).to.equal(lake.y)
				expect(kind).to.equal("lac")
			end
			-- Centre et quatre côtés de l'emprise de la Tour de la Guilde (1 120 x 1 500, tournée).
			for _, p in { { 0, 0 }, { 380, 600 }, { -380, -600 }, { 440, -280 }, { -440, 280 } } do
				local h, water = reader.sample(-3800 + p[1], -5400 + p[2])
				expect(water).to.equal(nil)
				expect(h > lake.y + 4).to.equal(true)
			end
			-- Pas des Roseaux : la route franchit la chaîne par une gorge, pas par une crête.
			local col = 0
			for _, route in Carte.routes do
				for sx, sz, sy in string.gmatch(route.points, "([^,;]+),([^,;]+),([^,;]+),[^,;]+") do
					local dx, dz = tonumber(sx) - 900, tonumber(sz) - 11300
					if route.id == "route_des_roseaux" and dx * dx + dz * dz < 1500 * 1500 then
						col = math.max(col, tonumber(sy))
					end
				end
			end
			expect(col > 300 and col < 640).to.equal(true)
			expect(reader.height(600, -17200) < 400).to.equal(true) -- Col Gelé
		end)

		it("entoure le continent de mer, même hors de la grille", function()
			for _, edge in { 32900, 33000, 60000 } do
				for along = -33000, 33000, 1500 do
					for _, p in
						{ { edge, along }, { -edge, along }, { along, edge }, { along, -edge } }
					do
						local h, water, kind = reader.sample(p[1], p[2])
						expect(h < -20).to.equal(true)
						expect(water).to.equal(0)
						expect(kind).to.equal("mer")
					end
				end
			end
		end)

		it("garde chaque rivière dans un lit, sous ses berges", function()
			local wet, dry = 0, 0
			for _, river in Carte.eaux.rivieres do
				local points = {}
				for x, z in string.gmatch(river.points, "([^,;]+),([^,;]+),[^,;]+,[^,;]+") do
					table.insert(points, { tonumber(x), tonumber(z) })
				end
				for i = 1, #points - 1, 3 do
					local a, b = points[i], points[i + 1]
					local dx, dz = b[1] - a[1], b[2] - a[2]
					local length = math.sqrt(dx * dx + dz * dz)
					local fall = 0
					if length > 0 then
						fall = math.abs(reader.raw(a[1], a[2]) - reader.raw(b[1], b[2]))
							/ length
							* 8
					end
					local h, water = reader.sample(a[1], a[2])
					-- Sous un lac, c'est l'eau du lac (et l'île de la Tour) qui commande.
					local inLake = false
					for _, lake in Carte.eaux.lacs do
						inLake = inLake
							or math.sqrt((a[1] - lake.x) ^ 2 + (a[2] - lake.z) ^ 2)
								< lake.r + 30
					end
					if inLake then
						continue
					end
					if water == nil or h >= water then
						error(`{river.id} à sec en {a[1]}, {a[2]}`)
					end
					wet += 1
					-- On s'écarte de l'eau jusqu'à la première berge : elle doit dominer la surface.
					for _, side in { 1, -1 } do
						-- La berge se compare à l'eau qui la touche ; dans une cascade, l'eau elle-même
						-- perd plusieurs studs d'un pas à l'autre : c'est la seule marge admise.
						local touching = water
						for d = 4, 160, 4 do
							local x = a[1] - dz / math.max(length, 1) * d * side
							local z = a[2] + dx / math.max(length, 1) * d * side
							local bank, level = reader.sample(x, z)
							if level == nil then
								local further = reader.sample(
									x - dz / math.max(length, 1) * 12 * side,
									z + dx / math.max(length, 1) * 12 * side
								)
								if math.max(bank, further) < touching - fall then
									error(
										`{river.id} : berge {further} sous l'eau {water} en {x}, {z}`
									)
								end
								dry += 1
								break
							end
							touching = level
						end
					end
				end
			end
			expect(wet > 300).to.equal(true)
			expect(dry > 500).to.equal(true)
		end)

		it("ne dépose jamais d'eau au-dessus du terrain sec voisin d'un lac", function()
			for _, lake in Carte.eaux.lacs do
				for degree = 0, 355, 5 do
					local a = math.rad(degree)
					for _, away in { lake.r + 30, lake.r + 45 } do
						local x, z = lake.x + math.cos(a) * away, lake.z + math.sin(a) * away
						local h, water = reader.sample(x, z)
						if water == nil and h < lake.y - 3 then
							error(`{lake.id} déborde en {x}, {z} : sol {h}, lac {lake.y}`)
						end
					end
				end
			end
		end)

		it("pose les routes au sec, à plat en travers et praticables à cheval", function()
			local checked = 0
			for _, route in Carte.routes do
				local before, bx, bz
				for sx, sz in string.gmatch(route.points, "([^,;]+),([^,;]+),[^,;]+,[^,;]+") do
					local x, z = tonumber(sx), tonumber(sz)
					local h, water, _, _, shore, axis, half, way = reader.sample(x, z)
					expect(way).to.be.ok()
					-- Au croisement de deux routes, la plus large l'emporte : on est sur son pavé.
					expect(axis < math.max(3, half + 1)).to.equal(true)
					-- Loin de l'eau : aux ponts, le lit de la rivière l'emporte.
					if water == nil and shore > 40 then
						if before then
							local run = math.sqrt((x - bx) ^ 2 + (z - bz) ^ 2)
							if run > 20 and math.abs(h - before) / run > 0.26 then
								error(`{route.id} : pente {math.abs(h - before) / run} en {x}, {z}`)
							end
						end
						for _, d in { { 0.7, 0 }, { -0.7, 0 }, { 0, 0.7 }, { 0, -0.7 } } do
							local side, _, _, _, _, a, w =
								reader.sample(x + d[1] * half, z + d[2] * half)
							if a <= w and math.abs(side - h) > 2.2 then
								error(`{route.id} : dévers de {side - h} en {x}, {z}`)
							end
						end
						before, bx, bz = h, x, z
						checked += 1
					else
						before = nil
					end
				end
			end
			expect(checked > 800).to.equal(true)
		end)

		it("lit un extrait rectangulaire comme le continent entier", function()
			-- Extrait bâti ici même : même grille, bords déclarés à la main.
			local copy = table.clone(Carte)
			copy.lignes, copy.case = Carte.taille, 2 * Carte.etendue / (Carte.taille - 1)
			copy.gauche, copy.haut = -Carte.etendue, -Carte.etendue
			local other = CarteRelief.new(copy)
			for x = -4000, 1500, 370 do
				expect(math.abs(other.height(x, 7000) - reader.height(x, 7000)) < 1e-6).to.equal(
					true
				)
			end
		end)

		it("est continu, déterministe et jamais lisse dans un pré", function()
			local bumps, previous = 0, nil
			for x = -1200, 600, 2 do
				local h = reader.height(x, 7400)
				expect(h).to.equal(reader.height(x, 7400))
				if previous then
					expect(math.abs(h - previous) < 3).to.equal(true)
				end
				previous = h
				bumps += math.abs(h - (reader.raw(x, 7400)))
			end
			expect(bumps / 901 > 0.3).to.equal(true)
		end)

		it("donne au village de départ une vallée douce entre deux hauteurs", function()
			for angle = 0, 350, 10 do
				for r = 60, 900, 60 do
					local x = -250 + math.cos(math.rad(angle)) * r
					local z = 7150 + math.sin(math.rad(angle)) * r
					local _, slope = reader.raw(x, z)
					expect(slope < 0.35).to.equal(true)
				end
			end
			expect(reader.height(-100, 7450) - reader.height(-250, 7150) > 35).to.equal(true)
			local north, south = -math.huge, -math.huge
			for x = -1800, 1500, 50 do
				north = math.max(north, reader.height(x, 6000))
				south = math.max(south, reader.height(x, 8900))
			end
			expect(north > 130 and south > 130).to.equal(true)
		end)
	end)
end
