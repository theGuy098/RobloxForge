--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local CaveAmbience = Loader.load("logic", "CaveAmbience")
local CavePlan = Loader.load("logic", "CavePlan")
local CaveAmbienceData = Loader.load("data", "CaveAmbienceData")
local PlateauData = Loader.load("data", "PlateauData")

local ENTRANCES = PlateauData.caves.entrances
local CHAMBER = PlateauData.caves.chamber

local function at(x: number, y: number, z: number): any
	return { x = x, y = y, z = z }
end

-- Point du couloir de l'entrée 1, à `dist` studs horizontaux de la bouche vers l'intérieur.
local function alongTunnel(dist: number): any
	local e = ENTRANCES[1]
	local rad = math.atan2(e.z, e.x)
	local r = math.sqrt(e.x * e.x + e.z * e.z) - dist
	return at(r * math.cos(rad), 50, r * math.sin(rad))
end

return function()
	describe("CaveAmbience", function()
		it("mesure la profondeur depuis le bord du dessus", function()
			expect(CaveAmbience.depth(at(PlateauData.topRadius, 50, 0))).to.equal(0)
			expect(CaveAmbience.depth(at(PlateauData.topRadius + 200, 50, 0))).to.equal(0)
			expect(CaveAmbience.depth(at(0, 60, 0))).to.equal(PlateauData.topRadius)
		end)

		it("croît vers le centre de la chambre", function()
			local near = CaveAmbience.depth(at(6000, 50, 0))
			local far = CaveAmbience.depth(at(2000, 50, 0))
			expect(far > near).to.equal(true)
		end)

		it("reconnaît la chambre près du centre et le couloir ailleurs", function()
			expect(CaveAmbience.roomKind(at(CHAMBER.x, CHAMBER.y, CHAMBER.z))).to.equal("chambre")
			expect(CaveAmbience.roomKind(alongTunnel(400))).to.equal("couloir")
		end)

		it("confie la vérité du vide à CavePlan.contains", function()
			local fake = {
				contains = function(x: number, y: number, z: number): boolean
					return x == 1 and y == 2 and z == 3
				end,
			}
			expect(CaveAmbience.isInside(at(1, 2, 3), fake)).to.equal(true)
			expect(CaveAmbience.isInside(at(0, 0, 0), fake)).to.equal(false)
		end)

		it("reconnaît le centre de la chambre comme vide avec le vrai CavePlan", function()
			expect(CaveAmbience.isInside(at(CHAMBER.x, CHAMBER.y, CHAMBER.z), CavePlan)).to.equal(
				true
			)
			expect(CaveAmbience.isInside(at(0, 200, 0), CavePlan)).to.equal(false)
		end)

		it("donne un poids d'entrée nul à la bouche et plein à 25 studs", function()
			local atMouth =
				CaveAmbience.entranceWeight(at(ENTRANCES[1].x, 46, ENTRANCES[1].z), ENTRANCES)
			expect(atMouth).to.equal(0)
			local far = CaveAmbience.entranceWeight(
				alongTunnel(CaveAmbienceData.TRANSITION_STUDS + 5),
				ENTRANCES
			)
			expect(far).to.equal(1)
		end)

		it("monte doucement dans la zone de transition", function()
			local half = CaveAmbience.entranceWeight(
				alongTunnel(CaveAmbienceData.TRANSITION_STUDS / 2),
				ENTRANCES
			)
			expect(half > 0.3 and half < 0.7).to.equal(true)
		end)

		it("vaut 1 sans entrée connue", function()
			expect(CaveAmbience.entranceWeight(at(0, 0, 0), {})).to.equal(1)
		end)

		it("est neutre hors grotte (profondeur nil)", function()
			local p = CaveAmbience.blend(nil, "couloir", at(0, 0, 0), ENTRANCES)
			expect(p.weight).to.equal(0)
			expect(p.ambientFactor).to.equal(1)
			expect(p.fogFactor).to.equal(1)
			expect(p.brightness).to.equal(0)
			expect(p.crystalScale).to.equal(1)
			expect(#p.echoes).to.equal(0)
		end)

		it("assombrit l'ambiance en pleine grotte", function()
			local depth = CaveAmbience.depth(alongTunnel(400))
			local p = CaveAmbience.blend(depth, "couloir", alongTunnel(400), ENTRANCES)
			expect(p.weight).to.equal(1)
			expect(p.ambientFactor < 1).to.equal(true)
			expect(p.fogFactor < 1).to.equal(true)
			expect(p.brightness < 0).to.equal(true)
		end)

		it("reste neutre à la bouche et monte dans le couloir (pas de saut)", function()
			local mouth = alongTunnel(0)
			local depth = CaveAmbience.depth(mouth)
			local p = CaveAmbience.blend(depth, "couloir", mouth, ENTRANCES)
			expect(p.ambientFactor).to.equal(1)
			expect(p.brightness).to.equal(0)
		end)

		it("donne une chambre plus sombre et plus contrastée qu'un couloir", function()
			local pos = at(CHAMBER.x, CHAMBER.y, CHAMBER.z)
			local depth = CaveAmbience.depth(pos)
			local room = CaveAmbience.blend(depth, "chambre", pos, ENTRANCES)
			local corridor = CaveAmbience.blend(depth, "couloir", pos, ENTRANCES)
			expect(room.ambientFactor < corridor.ambientFactor).to.equal(true)
			expect(room.contrast > corridor.contrast).to.equal(true)
		end)

		it("renvoie des teintes RGB entre 0 et 1", function()
			local pos = alongTunnel(300)
			local p = CaveAmbience.blend(CaveAmbience.depth(pos), "couloir", pos, ENTRANCES)
			for _, c in p.tint do
				expect(c >= 0 and c <= 1).to.equal(true)
			end
		end)

		it("fournit des échos à l'intérieur de la grotte", function()
			local pos = alongTunnel(300)
			local inside = CaveAmbience.blend(CaveAmbience.depth(pos), "couloir", pos, ENTRANCES)
			expect(#inside.echoes > 0).to.equal(true)
		end)

		it("scintille à la fréquence et l'amplitude annoncées", function()
			local lo, hi = math.huge, -math.huge
			for i = 0, 200 do
				local v = CaveAmbience.crystalPulse(i * 0.1, at(10, 0, 20))
				lo = math.min(lo, v)
				hi = math.max(hi, v)
			end
			expect(hi <= 1 + CaveAmbienceData.PULSE_AMPLITUDE + 1e-9).to.equal(true)
			expect(lo >= 1 - CaveAmbienceData.PULSE_AMPLITUDE - 1e-9).to.equal(true)
			expect(hi - lo > 0.1).to.equal(true)
		end)

		it("donne la même pulsation pour un même instant et une même position", function()
			local a = CaveAmbience.crystalPulse(12.5, at(40, 50, -30))
			local b = CaveAmbience.crystalPulse(12.5, at(40, 50, -30))
			expect(a).to.equal(b)
		end)

		it("décale la phase des cristaux selon leur position", function()
			local a = CaveAmbience.crystalPulse(3.0, at(10, 50, 0))
			local b = CaveAmbience.crystalPulse(3.0, at(97, 50, 41))
			expect(a ~= b).to.equal(true)
		end)

		it("tire les échos de façon déterministe dans les bornes", function()
			local delay, sound = CaveAmbience.echoAt(3, "chambre")
			local delay2, sound2 = CaveAmbience.echoAt(3, "chambre")
			expect(delay).to.equal(delay2)
			expect(sound).to.equal(sound2)
			expect(delay >= CaveAmbienceData.ECHO_MIN_SECONDS).to.equal(true)
			expect(delay <= CaveAmbienceData.ECHO_MAX_SECONDS).to.equal(true)
		end)

		it("ne tire que des sons de la liste du type de salle", function()
			local allowed = {}
			for _, s in CaveAmbienceData.kinds.couloir.echoes do
				allowed[s] = true
			end
			for i = 1, 30 do
				local _, sound = CaveAmbience.echoAt(i, "couloir")
				expect(allowed[sound] == true).to.equal(true)
			end
		end)

		it("choisit la bande de profondeur correspondant au seuil atteint", function()
			expect(CaveAmbience.bandFor(10).from).to.equal(0)
			expect(CaveAmbience.bandFor(2000).from).to.equal(1500)
			expect(CaveAmbience.bandFor(6000).from).to.equal(5000)
		end)

		it("ne dépasse pas une transition de 25 studs", function()
			expect(CaveAmbienceData.TRANSITION_STUDS).to.equal(25)
		end)
	end)
end
