--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Guide = Loader.load("logic", "Guide")

local function near(a: number, b: number): boolean
	return math.abs(a - b) < 1e-6
end

local ORIGIN = { x = 0, z = 0 }

return function()
	describe("Guide", function()
		describe("direction", function()
			it("donne le nord à -z, l'est à +x, le sud à +z", function()
				expect(Guide.describe(ORIGIN, { x = 0, z = -100 }).bearing).to.equal(0)
				expect(near(Guide.describe(ORIGIN, { x = 100, z = 0 }).bearing, 90)).to.equal(true)
				expect(near(Guide.describe(ORIGIN, { x = 0, z = 100 }).bearing, 180)).to.equal(true)
				expect(near(Guide.describe(ORIGIN, { x = -100, z = 0 }).bearing, 270)).to.equal(
					true
				)
			end)

			it("renvoie des secteurs de 0 (N) à 7 (NO), dans l'ordre", function()
				expect(Guide.describe(ORIGIN, { x = 0, z = -100 }).sector).to.equal(0)
				expect(Guide.describe(ORIGIN, { x = 100, z = -100 }).sector).to.equal(1)
				expect(Guide.describe(ORIGIN, { x = 100, z = 0 }).sector).to.equal(2)
				expect(Guide.describe(ORIGIN, { x = -100, z = -100 }).sector).to.equal(7)
			end)

			it("convertit la distance en mètres avec le facteur indicatif", function()
				local direction = Guide.describe(ORIGIN, { x = 1000, z = 0 })
				expect(direction.distance).to.equal(1000)
				expect(direction.metres).to.equal(280)
			end)

			it("refuse un point invalide au lieu de deviner", function()
				expect(Guide.describe(ORIGIN, { x = 0 / 0, z = 0 })).to.equal(nil)
				expect(Guide.describe(ORIGIN, { x = math.huge, z = 0 })).to.equal(nil)
				expect(Guide.describe(nil, ORIGIN)).to.equal(nil)
			end)
		end)

		describe("cible de l'objectif", function()
			local lookup = {
				places = { brechemoulin = { x = 10, z = 20 } },
				npcs = { brechemoulin_donneur = { x = 30, z = 40 } },
				zones = { rives = { x = 50, z = 60 } },
			}

			it("vise un lieu pour reach, un PNJ pour talk et deliver", function()
				expect(Guide.targetOf({ type = "reach", target = "brechemoulin" }, lookup).x).to.equal(
					10
				)
				expect(Guide.targetOf({ type = "talk", target = "brechemoulin_donneur" }, lookup).x).to.equal(
					30
				)
				expect(
					Guide.targetOf({ type = "deliver", target = "brechemoulin_donneur" }, lookup).x
				).to.equal(30)
			end)

			it("vise le centre de la zone pour kill, à partir de « zone_<id> »", function()
				expect(Guide.targetOf({ type = "kill", target = "zone_rives" }, lookup).z).to.equal(
					60
				)
				expect(Guide.targetOf({ type = "kill", target = "rives" }, lookup)).to.equal(nil)
			end)

			it("ne guide pas gather ni craft, qui n'ont pas de lieu fixe", function()
				expect(Guide.targetOf({ type = "gather", target = "bois" }, lookup)).to.equal(nil)
				expect(Guide.targetOf({ type = "craft", target = "epee" }, lookup)).to.equal(nil)
			end)

			it("renvoie nil pour une cible inconnue ou un objectif mal formé", function()
				expect(Guide.targetOf({ type = "reach", target = "inconnue" }, lookup)).to.equal(
					nil
				)
				expect(Guide.targetOf(nil, lookup)).to.equal(nil)
				expect(Guide.targetOf({ type = "reach" }, lookup)).to.equal(nil)
			end)
		end)

		describe("passeur", function()
			local far = { x = 10000, z = 0 }
			local nearTarget = { id = "pres", x = 9000, z = 0, passeur = { x = 9000, z = 5 } }
			local noFerry = { id = "sans", x = 9500, z = 0, passeur = nil }

			it(
				"propose le lieu le plus proche de la cible s'il fait gagner assez de distance",
				function()
					local ferry = Guide.bestFerry(far, ORIGIN, { nearTarget, noFerry })
					expect(ferry.id).to.equal("pres")
				end
			)

			it("ne propose rien quand le gain est trop petit", function()
				local close = { id = "proche", x = 500, z = 0, passeur = { x = 500, z = 0 } }
				expect(Guide.bestFerry(far, { x = 9000, z = 0 }, { close })).to.equal(nil)
			end)

			it("ignore un lieu sans passeur", function()
				expect(Guide.bestFerry(far, ORIGIN, { noFerry })).to.equal(nil)
			end)

			it("n'offre le passage gratuit qu'au lieu proposé, jamais à un autre", function()
				expect(Guide.freeRide("pres", far, ORIGIN, { nearTarget })).to.equal(true)
				expect(Guide.freeRide("autre", far, ORIGIN, { nearTarget })).to.equal(false)
				expect(Guide.freeRide("pres", nil, ORIGIN, { nearTarget })).to.equal(false)
			end)
		end)

		describe("note de niveau", function()
			it("signale une quête au-dessus du niveau du joueur, au-delà de la marge", function()
				local note = Guide.levelNote(20, 10)
				expect(note.kind).to.equal("above")
				expect(note.level).to.equal(20)
			end)

			it("signale un joueur au-dessus de la quête, au-delà de la marge", function()
				expect(Guide.levelNote(5, 20).kind).to.equal("below")
			end)

			it("ne dit rien dans la marge", function()
				expect(Guide.levelNote(10, 12)).to.equal(nil)
				expect(Guide.levelNote(10, 10)).to.equal(nil)
			end)

			it("refuse les niveaux non entiers ou absents", function()
				expect(Guide.levelNote(10.5, 1)).to.equal(nil)
				expect(Guide.levelNote(nil, 1)).to.equal(nil)
			end)
		end)
	end)
end
