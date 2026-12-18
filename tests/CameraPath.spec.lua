--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CameraPath = Loader.load("logic", "CameraPath")

local function vec(x, y, z)
	return { x = x, y = y, z = z }
end

local function key(t, pos, look, fov, extra)
	local point = { t = t, pos = pos, look = look, fov = fov or 60 }
	for name, value in extra or {} do
		point[name] = value
	end
	return point
end

-- Trajectoire rectiligne de 0 à 100 studs sur l'axe X, en `duration` secondes.
local function straight(duration, ease)
	return {
		key(0, vec(0, 0, 0), vec(100, 0, -10), 60, { ease = ease }),
		key(duration, vec(100, 0, 0), vec(200, 0, -10), 60),
	}
end

local function dist(a, b)
	local dx, dy, dz = a.x - b.x, a.y - b.y, a.z - b.z
	return math.sqrt(dx * dx + dy * dy + dz * dz)
end

return function()
	describe("échantillonnage", function()
		it("reste sur le premier point avant t = 0 et sur le dernier après la fin", function()
			local path = straight(2)
			expect(CameraPath.sample(path, -5).pos.x).to.equal(0)
			expect(CameraPath.sample(path, 99).pos.x).to.equal(100)
			expect(CameraPath.sample(path, 2).pos.x).to.equal(100)
		end)

		it("passe exactement par chaque point clé à son temps", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60),
				key(1, vec(30, 5, 0), vec(30, 5, -10), 50),
				key(3, vec(40, 9, 20), vec(40, 9, 10), 70),
			}
			local at1 = CameraPath.sample(path, 1)
			expect(at1.pos.x).to.be.near(30, 1e-9)
			expect(at1.pos.y).to.be.near(5, 1e-9)
			expect(at1.fov).to.be.near(50, 1e-9)
			local at3 = CameraPath.sample(path, 3)
			expect(at3.pos.z).to.be.near(20, 1e-9)
			expect(at3.look.z).to.be.near(10, 1e-9)
		end)

		it("est continue : pas de saut entre deux instants très proches", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60, { ease = "easeInOut" }),
				key(2, vec(60, 20, 10), vec(60, 20, -5), 40, { ease = "easeOut" }),
				key(4, vec(90, 10, -30), vec(90, 10, -40), 80),
			}
			local previous = CameraPath.sample(path, 0).pos
			for step = 1, 400 do
				local current = CameraPath.sample(path, step * 0.01).pos
				-- Vitesse maximale ~3 fois la moyenne (easeOut) : 1,5 studs par pas de 0,01 s est largement
				-- au-dessus, un vrai saut de position se mesurerait en dizaines de studs.
				expect(dist(previous, current) < 1.5).to.equal(true)
				previous = current
			end
		end)

		it("interpole linéairement au milieu d'un segment linéaire", function()
			local frame = CameraPath.sample(straight(2, "linear"), 1)
			expect(frame.pos.x).to.be.near(50, 1e-9)
			expect(frame.look.x).to.be.near(150, 1e-9)
		end)

		it("démarre lentement avec easeInOut et plus vite avec easeOut", function()
			local slow = CameraPath.sample(straight(2, "easeInOut"), 0.5).pos.x
			local fast = CameraPath.sample(straight(2, "easeOut"), 0.5).pos.x
			local linear = CameraPath.sample(straight(2, "linear"), 0.5).pos.x
			expect(slow < linear).to.equal(true)
			expect(fast > linear).to.equal(true)
		end)

		it("interpole le champ de vision avec la même courbe que la position", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 30),
				key(2, vec(10, 0, 0), vec(10, 0, -10), 90),
			}
			expect(CameraPath.sample(path, 1).fov).to.be.near(60, 1e-9)
		end)

		it("tient le point de départ jusqu'à un point coupé, puis saute", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60),
				key(1, vec(900, 0, 0), vec(900, 0, -10), 60, { cut = true }),
			}
			expect(CameraPath.sample(path, 0.5).pos.x).to.equal(0)
			expect(CameraPath.sample(path, 1).pos.x).to.equal(900)
		end)

		it("passe par le point de passage d'une spline Catmull-Rom à trois points", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60),
				key(1, vec(50, 40, 0), vec(50, 40, -10), 60),
				key(2, vec(100, 0, 0), vec(100, 0, -10), 60),
			}
			local middle = CameraPath.sample(path, 1).pos
			expect(middle.y).to.be.near(40, 1e-9)
			-- Entre les points, la courbe reste dans l'enveloppe des points voisins.
			local quarter = CameraPath.sample(path, 0.5).pos
			expect(quarter.y > 0).to.equal(true)
		end)

		it("accepte un temps non numérique et revient au premier point", function()
			local frame = CameraPath.sample(straight(2), 0 / 0)
			expect(frame.pos.x).to.equal(0)
		end)

		it("renvoie des copies : modifier le résultat ne change pas la trajectoire", function()
			local path = straight(2)
			local frame = CameraPath.sample(path, 0)
			frame.pos.x = 999
			expect(path[1].pos.x).to.equal(0)
		end)
	end)

	describe("durée et longueur", function()
		it("donne la durée par le temps du dernier point", function()
			expect(CameraPath.duration(straight(3.5))).to.equal(3.5)
		end)

		it("mesure la longueur d'un trajet rectiligne", function()
			expect(CameraPath.length(straight(2, "linear"))).to.be.near(100, 0.5)
		end)

		it("ignore le saut d'un plan coupé dans la longueur", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60),
				key(1, vec(0, 0, 0), vec(0, 0, -10), 60),
				key(2, vec(1000, 0, 0), vec(1000, 0, -10), 60, { cut = true }),
				key(3, vec(1000, 0, 0), vec(1000, 0, -10), 60),
			}
			expect(CameraPath.length(path)).to.be.near(0, 1e-9)
		end)

		it("additionne les segments d'un trajet en L", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60, { ease = "linear" }),
				key(1, vec(30, 0, 0), vec(30, 0, -10), 60, { ease = "linear" }),
				key(2, vec(30, 0, 40), vec(30, 0, 30), 60),
			}
			-- La courbe lisse le coude : sa longueur dépasse un peu le polygone (70 studs) sans s'en écarter.
			local length = CameraPath.length(path)
			expect(length > 69.5).to.equal(true)
			expect(length < 75).to.equal(true)
		end)
	end)

	describe("validation", function()
		it("accepte une trajectoire correcte", function()
			local ok = CameraPath.validate(straight(2))
			expect(ok).to.equal(true)
		end)

		it("refuse une trajectoire d'un seul point", function()
			local ok, reason = CameraPath.validate({ key(0, vec(0, 0, 0), vec(0, 0, -10), 60) })
			expect(ok).to.equal(false)
			expect(type(reason)).to.equal("string")
		end)

		it("refuse un premier point qui n'est pas à t = 0", function()
			local path = straight(2)
			path[1].t = 0.5
			local ok = CameraPath.validate(path)
			expect(ok).to.equal(false)
		end)

		it("refuse des temps qui ne croissent pas strictement", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60),
				key(1, vec(10, 0, 0), vec(10, 0, -10), 60),
				key(1, vec(20, 0, 0), vec(20, 0, -10), 60),
			}
			expect(CameraPath.validate(path)).to.equal(false)
		end)

		it("refuse un champ de vision sous 20 degrés", function()
			local path = straight(2)
			path[2].fov = 19
			expect(CameraPath.validate(path)).to.equal(false)
		end)

		it("refuse un champ de vision au-dessus de 100 degrés", function()
			local path = straight(2)
			path[2].fov = 101
			expect(CameraPath.validate(path)).to.equal(false)
		end)

		it("accepte les bornes exactes du champ de vision", function()
			local path = straight(2)
			path[1].fov = 20
			path[2].fov = 100
			expect(CameraPath.validate(path)).to.equal(true)
		end)

		it("refuse un saut de position de plus de 400 studs sans cut", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60),
				key(2, vec(401, 0, 0), vec(401, 0, -10), 60),
			}
			local ok, reason = CameraPath.validate(path)
			expect(ok).to.equal(false)
			expect(string.find(reason, "saut", 1, true) ~= nil).to.equal(true)
		end)

		it("accepte un saut de 400 studs exactement", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60),
				key(2, vec(400, 0, 0), vec(400, 0, -10), 60),
			}
			expect(CameraPath.validate(path)).to.equal(true)
		end)

		it("accepte un grand saut lorsque le point est marqué cut", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60),
				key(2, vec(900, 0, 0), vec(900, 0, -10), 60, { cut = true }),
			}
			expect(CameraPath.validate(path)).to.equal(true)
		end)

		it("refuse une cible confondue avec la caméra", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60),
				key(1, vec(5, 0, 0), vec(5, 0, 0), 60),
			}
			expect(CameraPath.validate(path)).to.equal(false)
		end)

		it("refuse une courbe d'accélération inconnue", function()
			local path = straight(2, "bounce")
			expect(CameraPath.validate(path)).to.equal(false)
		end)

		it("refuse une coordonnée non finie", function()
			local path = straight(2)
			path[2].pos.y = 0 / 0
			expect(CameraPath.validate(path)).to.equal(false)
		end)

		it("refuse une valeur qui n'est pas une trajectoire", function()
			expect(CameraPath.validate(nil)).to.equal(false)
			expect(CameraPath.validate("abc")).to.equal(false)
		end)
	end)

	describe("placement autour d'un sujet", function()
		it("ne fait que déplacer la trajectoire quand l'orientation est nulle", function()
			local placed = CameraPath.relativeTo(straight(2), vec(10, 5, -3), 0)
			expect(placed[1].pos.x).to.be.near(10, 1e-9)
			expect(placed[1].pos.y).to.be.near(5, 1e-9)
			expect(placed[1].pos.z).to.be.near(-3, 1e-9)
		end)

		it(
			"tourne de 90 degrés comme CFrame.Angles(0, 90°, 0) : l'avant -Z devient -X",
			function()
				local forward = {
					key(0, vec(0, 0, 0), vec(0, 0, -10), 60),
					key(1, vec(0, 0, -5), vec(0, 0, -15), 60),
				}
				local placed = CameraPath.relativeTo(forward, vec(0, 0, 0), 90)
				expect(placed[1].look.x).to.be.near(-10, 1e-9)
				expect(placed[1].look.z).to.be.near(0, 1e-9)
			end
		)

		it("retourne le plan à 180 degrés", function()
			local placed = CameraPath.relativeTo(straight(2), vec(0, 0, 0), 180)
			expect(placed[2].pos.x).to.be.near(-100, 1e-9)
			expect(placed[2].pos.z).to.be.near(0, 1e-9)
		end)

		it("conserve la distance au centre de rotation", function()
			local original = straight(2)
			local placed = CameraPath.relativeTo(original, vec(0, 0, 0), 37)
			expect(dist(placed[2].pos, vec(0, 0, 0))).to.be.near(
				dist(original[2].pos, vec(0, 0, 0)),
				1e-6
			)
		end)

		it("garde la cible à la même distance de la caméra", function()
			local original = straight(2)
			local placed = CameraPath.relativeTo(original, vec(4, 0, 4), 123)
			local before = dist(original[1].look, original[1].pos)
			local after = dist(placed[1].look, placed[1].pos)
			expect(after).to.be.near(before, 1e-6)
		end)

		it("conserve le temps, le champ de vision, la courbe et le cut", function()
			local original = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 55, { ease = "easeOut" }),
				key(2, vec(20, 0, 0), vec(20, 0, -10), 75, { cut = true }),
			}
			local placed = CameraPath.relativeTo(original, vec(0, 0, 0), 30)
			expect(placed[2].t).to.equal(2)
			expect(placed[1].fov).to.equal(55)
			expect(placed[1].ease).to.equal("easeOut")
			expect(placed[2].cut).to.equal(true)
		end)

		it("ne modifie jamais la trajectoire d'origine", function()
			local original = straight(2)
			CameraPath.relativeTo(original, vec(50, 0, 50), 45)
			expect(original[2].pos.x).to.equal(100)
			expect(original[2].pos.z).to.equal(0)
		end)
	end)

	describe("troncature", function()
		it("termine au temps demandé sur la position d'origine à cet instant", function()
			local path = straight(4, "linear")
			local trimmed = CameraPath.trim(path, 1)
			expect(trimmed[#trimmed].t).to.equal(1)
			expect(trimmed[#trimmed].pos.x).to.be.near(25, 1e-9)
		end)

		it("produit une trajectoire valide qui garde les points antérieurs", function()
			local path = {
				key(0, vec(0, 0, 0), vec(0, 0, -10), 60),
				key(1, vec(30, 0, 0), vec(30, 0, -10), 60),
				key(3, vec(90, 0, 0), vec(90, 0, -10), 60),
			}
			local trimmed = CameraPath.trim(path, 2)
			expect(#trimmed).to.equal(3)
			expect(CameraPath.validate(trimmed)).to.equal(true)
		end)
	end)
end
