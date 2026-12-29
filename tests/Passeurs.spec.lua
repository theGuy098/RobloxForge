--!nocheck
local Loader = (require :: any)("./support/Loader")
local Passeurs = Loader.load("logic", "Passeurs")
local Transport = Loader.load("logic", "Transport")
local MarketData = Loader.load("data", "MarketData")
local PasseursData = Loader.load("data", "PasseursData")
local CoffresData = Loader.load("data", "CoffresData")
local Textes = if game ~= nil
	then (require :: any)(game:GetService("ReplicatedStorage").Shared.data.textes.Marche)
	else (require :: any)("../src/shared/data/textes/Marche")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)
local FROM, TO = "val_daube", "brechemoulin"

local function new()
	return Passeurs.new(PasseursData, CoffresData.towns, Transport.new(MarketData))
end

local function profile()
	local data = schema.default(0)
	data.ecus = 500
	data.discovered = { [FROM] = true, [TO] = true }
	return data
end

local function yes()
	return true
end

return function()
	describe("Passeurs", function()
		it("fait payer la distance et le poids, et prend du temps", function()
			local book, data = new(), profile()
			local empty = book.quote(data, FROM, TO, 0)
			expect(empty.cost > PasseursData.rates.baseCost).to.equal(true)
			expect(empty.seconds > 0).to.equal(true)
			data.materials.fer_brut = 80
			expect(book.quote(data, FROM, TO, 0).cost > empty.cost).to.equal(true)
			expect((schema.validate(data))).to.equal(true)
		end)

		it("ne mène qu'aux villes connues, depuis celle où l'on est", function()
			local book, data = new(), profile()
			local function refusal(here, from, to)
				local trip, reason = book.depart("a", data, here, from, to, 0, 0)
				expect(trip).to.equal(nil)
				return reason
			end
			expect(refusal(nil, FROM, TO)).to.equal("not_here")
			expect(refusal(TO, FROM, TO)).to.equal("not_here")
			expect(refusal(FROM, FROM, "aureval")).to.equal("not_discovered")
			expect(refusal(FROM, FROM, "nulle_part")).to.equal("unknown_place")
			expect(refusal(FROM, FROM, 0 / 0)).to.equal("unknown_place")
			expect(refusal(FROM, FROM, FROM)).to.equal("same_place")
			data.ecus = 1
			expect(refusal(FROM, FROM, TO)).to.equal("not_enough_ecus")
			data.ecus = 500
			data.materials.fer_brut = 101 -- 303 de poids pour 300 de capacité
			expect(refusal(FROM, FROM, TO)).to.equal("overloaded")
			expect(data.ecus).to.equal(500)
		end)

		it("découvre les villes traversées", function()
			local book, data = new(), schema.default(0)
			book.discover(data, -250, 7150)
			expect(data.discovered.val_daube).to.equal(true)
			expect(data.discovered.aureval).to.equal(nil)
			expect((schema.validate(data))).to.equal(true)
		end)

		it("débite une seule fois, à l'arrivée", function()
			local book, data = new(), profile()
			local trip = book.depart("a", data, FROM, FROM, TO, 0, 100)
			expect(data.ecus).to.equal(500)
			local again, reason = book.depart("a", data, FROM, FROM, TO, 0, 100)
			expect(again).to.equal(nil)
			expect(reason).to.equal("busy")
			local ok, early = book.arrive("a", data, FROM, 0, 100, yes)
			expect(ok).to.equal(false)
			expect(early).to.equal("too_early")
			expect((book.arrive("a", data, FROM, 0, trip.readyAt, yes))).to.equal(true)
			expect(data.ecus).to.equal(500 - trip.cost)
			expect((book.arrive("a", data, FROM, 0, trip.readyAt, yes))).to.equal(false)
			expect(data.ecus).to.equal(500 - trip.cost)
		end)

		it("ne prend rien quand le voyage n'a pas lieu", function()
			local function attempt(expected, change, here, move)
				local book, data = new(), profile()
				local trip = book.depart("a", data, FROM, FROM, TO, 0, 0)
				if change then
					change(data)
				end
				local ecus = data.ecus
				local ok, reason = book.arrive("a", data, here, 0, trip.readyAt, move or yes)
				expect(ok).to.equal(false)
				expect(reason).to.equal(expected)
				expect(data.ecus).to.equal(ecus)
				expect(book.trip("a")).to.equal(nil)
			end
			attempt("left_town", nil, nil)
			attempt("load_changed", function(data)
				data.materials.fer_brut = 90
			end, FROM)
			attempt("overloaded", function(data)
				data.materials.fer_brut = 200
			end, FROM)
			attempt("not_enough_ecus", function(data)
				data.ecus = 0
			end, FROM)
			attempt("travel_failed", nil, FROM, function()
				return false
			end)
		end)

		it("s'annule sans frais", function()
			local book, data = new(), profile()
			book.depart("a", data, FROM, FROM, TO, 0, 0)
			expect(book.cancel("a")).to.equal(true)
			expect(book.cancel("a")).to.equal(false)
			expect((book.arrive("a", data, FROM, 0, 999, yes))).to.equal(false)
			expect(data.ecus).to.equal(500)
		end)

		it("a ses textes dans les deux langues", function()
			for key in Textes.fr do
				expect(Textes.en[key] ~= nil).to.equal(true)
			end
			for key in Textes.en do
				expect(Textes.fr[key] ~= nil).to.equal(true)
			end
		end)
	end)
end
