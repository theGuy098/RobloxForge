--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SafeGround = Loader.load("logic", "SafeGround")

-- Monde de test : une liste de boîtes {x0,x1,z0,z1,y0,y1,material,solid}. Un rayon touche la boîte
-- qu'il traverse ; la normale est verticale pour une face du dessus, horizontale sinon.
local function world(boxes)
	return function(ox, oy, oz, dx, dy, dz)
		local best, bestT = nil, math.huge
		-- Échantillonnage fin : suffisant pour des boîtes alignées sur les axes.
		local steps = 200
		for step = 0, steps do
			local t = step / steps
			local px, py, pz = ox + dx * t, oy + dy * t, oz + dz * t
			for _, box in boxes do
				-- Comme Roblox : un rayon parti de l'intérieur d'une pièce ne la touche pas.
				local startsInside = ox >= box.x0
					and ox <= box.x1
					and oz >= box.z0
					and oz <= box.z1
					and oy <= box.y1
					and oy >= box.y0
				if
					not startsInside
					and px >= box.x0
					and px <= box.x1
					and pz >= box.z0
					and pz <= box.z1
					and py <= box.y1
					and py >= box.y0
				then
					if t < bestT then
						bestT = t
						best = {
							y = if dy < 0 then box.y1 else py,
							material = box.material or "Grass",
							normalY = box.normalY or (if dy < 0 then 1 else 0),
						}
					end
				end
			end
			if best then
				return best
			end
		end
		return nil
	end
end

local FLOOR = { x0 = -500, x1 = 500, z0 = -500, z1 = 500, y0 = -50, y1 = 10 }

return function()
	describe("SafeGround : point d'arrivée vérifié", function()
		it("accepte un sol plat dégagé et renvoie sa hauteur", function()
			local y, reason = SafeGround.check(world({ FLOOR }), 0, 0)
			expect(reason).to.equal(nil)
			expect(y).to.equal(10)
		end)

		it("refuse le vide : aucun sol sous le point", function()
			local y, reason = SafeGround.check(world({}), 0, 0)
			expect(y).to.equal(nil)
			expect(reason).to.equal("no_ground")
			local _, farReason = SafeGround.check(world({ FLOOR }), 5000, 0)
			expect(farReason).to.equal("no_ground")
		end)

		it("refuse l'eau", function()
			local sea =
				{ x0 = -500, x1 = 500, z0 = -500, z1 = 500, y0 = -50, y1 = 0, material = "Water" }
			local y, reason = SafeGround.check(world({ sea }), 0, 0)
			expect(y).to.equal(nil)
			expect(reason).to.equal("water")
		end)

		it("refuse une pente trop raide", function()
			local slope =
				{ x0 = -500, x1 = 500, z0 = -500, z1 = 500, y0 = -50, y1 = 10, normalY = 0.4 }
			local _, reason = SafeGround.check(world({ slope }), 0, 0)
			expect(reason).to.equal("too_steep")
		end)

		it("refuse un point collé à un mur", function()
			local wall = { x0 = 1, x1 = 3, z0 = -5, z1 = 5, y0 = 10, y1 = 30 }
			local _, reason = SafeGround.check(world({ FLOOR, wall }), 0, 0)
			expect(reason).to.equal("wall")
		end)

		it("refuse un point sous un plafond bas, accepte un plafond à plus de 5 studs", function()
			local low = { x0 = -5, x1 = 5, z0 = -5, z1 = 5, y0 = 13, y1 = 14 }
			local _, reason = SafeGround.check(world({ FLOOR, low }), 0, 0)
			expect(reason).to.equal("low_ceiling")
			local high = { x0 = -5, x1 = 5, z0 = -5, z1 = 5, y0 = 17, y1 = 18 }
			local y = SafeGround.check(world({ FLOOR, high }), 0, 0)
			expect(y).to.equal(10)
		end)

		it("find décale le point hors d'un mur, et refuse si rien n'est sûr alentour", function()
			local wall = { x0 = -1, x1 = 1, z0 = -1, z1 = 1, y0 = 10, y1 = 30 }
			local point = SafeGround.find(world({ FLOOR, wall }), 0, 0)
			expect(point ~= nil).to.equal(true)
			expect(math.abs(point.x) + math.abs(point.z) > 3).to.equal(true)
			local nothing, reason = SafeGround.find(world({}), 0, 0)
			expect(nothing).to.equal(nil)
			expect(reason).to.equal("no_ground")
		end)

		it("refuse le toit d'un bâtiment : le sol est plus bas que la surface touchée", function()
			local house = { x0 = -10, x1 = 10, z0 = -10, z1 = 10, y0 = 10, y1 = 30 }
			local _, reason = SafeGround.check(world({ FLOOR, house }), 0, 0)
			expect(reason).to.equal("elevated")
			local point = SafeGround.find(world({ FLOOR, house }), 0, 0)
			expect(point ~= nil).to.equal(true)
			expect(math.max(math.abs(point.x), math.abs(point.z)) > 10).to.equal(true)
		end)

		it("refuse une coordonnée non finie", function()
			local _, reason = SafeGround.check(world({ FLOOR }), 0 / 0, 0)
			expect(reason).to.equal("no_ground")
		end)
	end)
end
