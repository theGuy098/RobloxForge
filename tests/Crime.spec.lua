--!nocheck
-- Le crime (PD §14.3) : états, prime, témoins, amende, réparation, profil absent ou abîmé, textes, remotes.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Crime = Loader.load("logic", "Crime")
local CrimeData = Loader.load("data", "CrimeData")
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local Validators = Loader.load("logic", "Validators")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local schema = DataSchema.new(PlayerDefaults)

local function murder(data, victim, day, witnesses)
	return Crime.murder(data, { victimId = victim, level = 60, day = day, witnesses = witnesses })
end

return function()
	describe("Crime", function()
		it("lit un champ absent ou abîmé sans rien écrire", function()
			local data = {}
			expect(Crime.read(data).state).to.equal("innocent")
			expect(data.crime).to.equal(nil)
			expect(Crime.read(nil).bounty).to.equal(0)
			local record = Crime.read({
				crime = {
					state = "roi",
					bounty = -5,
					sentence = 0 / 0,
					deposit = 1e18,
					victims = 3,
				},
			})
			expect(record.state).to.equal("innocent")
			expect(record.bounty).to.equal(0)
			expect(record.sentence).to.equal(0)
			expect(record.deposit).to.equal(0)
			Crime.aggression(nil, 10)
		end)
		it("innocent, suspect, puis innocent après le temps de jeu", function()
			local data = {}
			expect(Crime.aggression(data, 10)).to.equal("suspect")
			for _ = 1, 1197 do
				expect(Crime.tick(data, 0.5)).to.equal(false)
			end
			Crime.tick(data, 2)
			expect(data.crime.state).to.equal("innocent")
		end)
		it("meurtre : criminel, prime à l'heure de gain, témoins plafonnés", function()
			local data = {}
			-- Niveau 60 : 1 200 écus par heure, le quart par meurtre.
			expect(murder(data, 2, 1)).to.equal(300)
			expect(data.crime.state).to.equal("criminel")
			expect(murder(data, 3, 1, 2)).to.equal(360)
			expect(murder(data, 4, 1, 999)).to.equal(450)
		end)
		it("la même victime le même jour n'ajoute rien, sauf après une amende", function()
			local data = { ecus = 10000 }
			murder(data, 2, 1)
			expect(murder(data, 2, 1)).to.equal(0)
			expect(murder(data, 2, 2)).to.equal(300)
			Crime.payFine(data)
			expect(murder(data, 2, 2)).to.equal(300)
		end)
		it("borne la prime et la liste des victimes", function()
			local data = {}
			for victim = 1, 100 do
				murder(data, victim, victim)
			end
			expect(data.crime.bounty).to.equal(1200 * CrimeData.bountyMaxHours)
			local kept = 0
			for _ in data.crime.victims do
				kept += 1
			end
			expect(kept).to.equal(CrimeData.victimsKept)
		end)
		it("fait baisser la prime avec le temps de jeu, jusqu'à l'innocence", function()
			local data = {}
			murder(data, 2, 1)
			Crime.tick(data, 1800)
			expect(math.abs(data.crime.bounty - 150) <= 1).to.equal(true)
			Crime.tick(data, 1900)
			expect(data.crime.state).to.equal("innocent")
			Crime.tick(data, -100)
			Crime.tick(data, 0 / 0)
			expect(data.crime.bounty).to.equal(0)
		end)
		it("amende : atomique, l'argent sort du jeu", function()
			local data = { ecus = 449 }
			murder(data, 2, 1)
			local paid, why = Crime.payFine(data)
			expect(paid).to.equal(nil)
			expect(why).to.equal("not_enough")
			expect(data.ecus).to.equal(449)
			expect(data.crime.state).to.equal("criminel")
			data.ecus = 500
			expect(Crime.payFine(data)).to.equal(450)
			expect(data.ecus).to.equal(50)
			expect(data.crime.state).to.equal("innocent")
			local _, nothing = Crime.payFine(data)
			expect(nothing).to.equal("nothing_due")
		end)
		it("réparation : moitié à la victime, seulement à une vraie victime", function()
			local data, victim = { ecus = 1000 }, { ecus = 0 }
			murder(data, 2, 1)
			local _, why = Crime.repair(data, victim, 3, 100)
			expect(why).to.equal("not_victim")
			_, why = Crime.repair(data, data, 2, 100)
			expect(why).to.equal("not_victim")
			for _, amount in { -5, 0, 1.5, 0 / 0, math.huge } do
				expect(Crime.repair(data, victim, 2, amount)).to.equal(nil)
			end
			expect(Crime.repair(data, victim, 2, 100)).to.equal(100)
			expect(data.ecus).to.equal(900)
			expect(victim.ecus).to.equal(50)
			expect(Crime.repair(data, victim, 2, 10000)).to.equal(200)
			expect(data.crime.state).to.equal("innocent")
		end)
		it("dépôt de la victime : débité, borné, jamais créé", function()
			local data, victim = {}, { ecus = 5000 }
			murder(data, 2, 1)
			expect(Crime.deposit(data, victim, 3, 100)).to.equal(nil)
			expect(Crime.deposit(data, victim, 2, 10)).to.equal(nil)
			expect(Crime.deposit(data, victim, 2, -100)).to.equal(nil)
			expect(Crime.deposit(data, victim, 2, 2400)).to.equal(2400)
			local _, why = Crime.deposit(data, victim, 2, 50)
			expect(why).to.equal("too_much")
			expect(victim.ecus).to.equal(2600)
			expect(data.crime.bounty).to.equal(2700)
			expect(data.crime.deposit).to.equal(2400)
		end)
		it("les complices et les absents ne témoignent pas", function()
			local function p(id, x, extra)
				local w = { userId = id, x = x, z = 0 }
				for key, value in extra or {} do
					w[key] = value
				end
				return w
			end
			local seen = Crime.witnesses(p(1, 0, { partyId = 9, guildId = "g" }), p(2, 0), {
				p(1, 0),
				p(2, 0),
				p(3, 10),
				p(4, 10, { partyId = 9 }),
				p(5, 10, { guildId = "g" }),
				p(6, 10, { alive = false }),
				p(7, 500),
			})
			expect(#seen).to.equal(1)
			expect(seen[1]).to.equal(3)
		end)
		it("effets sur les gardes et les prix", function()
			local data = {}
			expect(Crime.effects(data).pricesRefused).to.equal(false)
			Crime.aggression(data, 10)
			expect(Crime.effects(data).guardsWatch).to.equal(true)
			murder(data, 2, 1)
			expect(Crime.effects(data).guardsHostile).to.equal(true)
			expect(Crime.effects(data).pricesRefused).to.equal(true)
		end)
		it("garde un profil valide, champs du module compris, après réparation", function()
			local data = schema.default(1000)
			murder(data, 2, 1)
			expect(schema.validate(data)).to.equal(true)
			local repaired = DataHealth.repair(data)
			expect(schema.validate(repaired)).to.equal(true)
			expect(repaired.crime.victims["2"]).to.equal(1)
			expect(repaired.crime.level).to.equal(60)
		end)
	end)

	describe("Crime : textes et remotes", function()
		it(
			"a les mêmes clés préfixées et les mêmes trous en français et en anglais",
			function()
				local texts = if game ~= nil
					then require(game:GetService("ReplicatedStorage").Shared.data.textes.Crime)
					else require("../src/shared/data/textes/Crime")
				local count = 0
				for key, text in texts.fr do
					count += 1
					expect(string.sub(key, 1, 6)).to.equal("crime_")
					expect(texts.en[key]).to.be.ok()
					expect(string.match(text, "{%w+}")).to.equal(
						string.match(texts.en[key], "{%w+}")
					)
				end
				for key in texts.en do
					expect(texts.fr[key]).to.be.ok()
					count -= 1
				end
				expect(count).to.equal(0)
			end
		)
		it("déclare des remotes sans doublon, avec une cadence", function()
			local seen = {}
			for _, name in { "Crime", "Pvp" } do
				local build = if game ~= nil
					then require(game:GetService("ReplicatedStorage").Shared.data.remotes[name])
					else require("../src/shared/data/remotes/" .. name)
				for _, definition in build(Validators) do
					expect(seen[definition.name]).to.equal(nil)
					seen[definition.name] = true
					expect(definition.rate.capacity > 0).to.equal(true)
				end
			end
		end)
	end)
end
