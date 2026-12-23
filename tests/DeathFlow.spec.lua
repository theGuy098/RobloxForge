--!nocheck
-- Mort sur le profil (PD §14.1). Remplace les tests de l'ancienne règle (« jamais de niveau ni d'objet »).
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DeathFlow = Loader.load("logic", "DeathFlow")
local Progression = Loader.load("logic", "Progression")
local Durability = Loader.load("logic", "Durability")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local ProgressionData = Loader.load("data", "ProgressionData")

local schema = DataSchema.new(PlayerDefaults)
local curve = Progression.new(ProgressionData.xp)
local RULES = { xpRequired = curve.xpRequired, stats = PlayerDefaults }

local function seeded(seed)
	local state = seed
	return function()
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

local function item(level, extra)
	local it =
		{ defId = "epee", itemLevel = level or 10, rarity = "commun", power = 20, damaged = false }
	for key, value in extra or {} do
		it[key] = value
	end
	return it
end

-- Profil valide au niveau demandé, tous les points dans la Force jusqu'au plafond.
local function profile(level, xp)
	local data = schema.default(1000)
	data.level = level
	data.xp = xp or 0
	local start = PlayerDefaults.startingStatPoints
	local expected = PlayerDefaults.pointsPerLevel * level + start * #PlayerDefaults.statNames
	local cap = math.floor(expected * PlayerDefaults.maxStatShare)
	local force = math.min(cap, expected - start * (#PlayerDefaults.statNames - 1))
	data.stats[PlayerDefaults.statNames[1]] = force
	data.unspentPoints = expected - force - start * (#PlayerDefaults.statNames - 1)
	data.items = { arme = item(10), sac = item(10, { durability = 5 }) }
	data.equippedWeaponId = "arme"
	data.materials = { fer_brut = 30 }
	return data
end

local function count(map)
	local n = 0
	for _ in map do
		n += 1
	end
	return n
end

return function()
	describe("DeathFlow", function()
		it("monstre : un tiers de niveau, 10 d'usure, aucun objet perdu", function()
			local needed = curve.xpRequired(20)
			local data = profile(20, needed - 1)
			local report = DeathFlow.apply(data, { cause = "monster" }, RULES)
			expect(report.xpLost).to.equal(math.floor(needed * 0.33 + 0.5))
			expect(data.xp).to.equal(needed - 1 - report.xpLost)
			expect(data.level).to.equal(20)
			expect(count(data.items)).to.equal(2)
			expect(data.materials.fer_brut).to.equal(30)
			expect(data.items.arme.durability).to.equal(90)
			expect(data.items.sac.durability).to.equal(0)
			expect(report.brokenItems).to.equal(1)
			expect(Durability.itemEfficiency(data.items.sac)).to.equal(0.3)
			expect(schema.validate(data)).to.equal(true)
		end)

		it("sous le niveau 100, la barre s'arrête à zéro", function()
			local data = profile(99, 5)
			local report = DeathFlow.apply(data, { cause = "environment" }, RULES)
			expect(data.level).to.equal(99)
			expect(data.xp).to.equal(0)
			expect(report.xpLost).to.equal(5)
			expect(report.levelsLost).to.equal(0)
		end)

		it("au niveau 100, on perd un niveau, trois points, et le profil reste valide", function()
			local data = profile(100, 0)
			local before = data.unspentPoints
			local force = data.stats[PlayerDefaults.statNames[1]]
			local report = DeathFlow.apply(data, { cause = "monster" }, RULES)
			expect(report.levelsLost).to.equal(1)
			expect(data.level).to.equal(99)
			expect(data.xp).to.equal(
				curve.xpRequired(99) - math.floor(curve.xpRequired(100) * 0.33 + 0.5)
			)
			local total = data.unspentPoints
			for _, value in data.stats do
				total += value
			end
			expect(total).to.equal(3 * 99 + 10 * #PlayerDefaults.statNames)
			expect(before + force > data.unspentPoints + data.stats[PlayerDefaults.statNames[1]]).to.equal(
				true
			)
			local ok, reason = schema.validate(data)
			expect(reason).to.equal(nil)
			expect(ok).to.equal(true)
		end)

		it("retire de l'équipement ce que le nouveau niveau ne permet plus", function()
			local data = profile(100, 0)
			data.items.arme.itemLevel = 120
			local report = DeathFlow.apply(data, { cause = "monster" }, RULES)
			expect(report.unequipped).to.equal(1)
			expect(data.equippedWeaponId).to.equal(nil)
			expect(data.items.arme ~= nil).to.equal(true)
		end)

		it("avant le niveau 5, mourir ne coûte rien", function()
			local data = profile(4, 30)
			local report = DeathFlow.apply(data, { cause = "monster" }, RULES)
			expect(report.xpLost).to.equal(0)
			expect(data.xp).to.equal(30)
			expect(data.items.arme.durability).to.equal(nil)
		end)

		it("joueur : objets et piles tombent, l'histoire et le livre actif restent", function()
			local data = profile(50, 100)
			data.items.sac.storyItem = true
			data.books = { b1 = { classId = PlayerDefaults.classIds[1], state = "free" } }
			local report = DeathFlow.apply(data, {
				cause = "player",
				killerLevel = 50,
				rng = function()
					return 0
				end,
			}, RULES)
			expect(data.xp).to.equal(100)
			expect(#report.dropped).to.equal(3)
			expect(data.items.arme).to.equal(nil)
			expect(data.items.sac ~= nil).to.equal(true)
			expect(data.equippedWeaponId).to.equal(nil)
			expect(data.materials.fer_brut).to.equal(nil)
			expect(data.books.b1).to.equal(nil)
			expect(data.items.sac.durability).to.equal(0)
			expect(schema.validate(data)).to.equal(true)
		end)

		it("refuse sans rien écrire une entrée invalide", function()
			local data = profile(50, 100)
			for _, context in { { cause = "?" }, { cause = "player" } } do
				expect(DeathFlow.apply(data, context, RULES)).to.equal(nil)
			end
			expect(DeathFlow.apply(nil, { cause = "monster" }, RULES)).to.equal(nil)
			expect(data.xp).to.equal(100)
			expect(data.items.arme.durability).to.equal(nil)
		end)

		it("ne pénalise pas deux fois en moins de 5 secondes", function()
			expect(DeathFlow.canPenalize(nil, 100)).to.equal(true)
			local ok, reason = DeathFlow.canPenalize(100, 104)
			expect(ok).to.equal(false)
			expect(reason).to.equal("cooldown")
			expect(DeathFlow.canPenalize(100, 105)).to.equal(true)
			expect(DeathFlow.canPenalize(100, 99)).to.equal(false)
			expect(DeathFlow.canPenalize(nil, 0 / 0)).to.equal(false)
		end)

		it("revient au dernier endroit sûr, sinon au point de repli", function()
			local data = profile(10)
			local fallback = { x = 0, y = 5, z = 0 }
			expect(DeathFlow.respawnPoint(data.lastSafe, fallback).y).to.equal(5)
			expect(DeathFlow.setLastSafe(data, { x = 3, y = 4, z = 5 }, "val_daube")).to.equal(true)
			expect(DeathFlow.respawnPoint(data.lastSafe, fallback).x).to.equal(3)
			expect(DeathFlow.setLastSafe(data, { x = 0 / 0, y = 0, z = 0 })).to.equal(false)
			expect(schema.validate(data)).to.equal(true)
			expect(DeathFlow.respawnPoint(nil, nil)).to.equal(nil)
		end)

		it(
			"simulation : 600 morts à graine fixe, profil toujours valide, rien de créé",
			function()
				local rng = seeded(20261223)
				local data = profile(110, 0)
				for i = 1, 40 do
					data.items["x" .. i] = item(10)
				end
				local onGround = 0
				local initial = count(data.items)
				for turn = 1, 600 do
					local cause = if rng() < 0.3 then "player" else "monster"
					local report = DeathFlow.apply(
						data,
						{ cause = cause, killerLevel = data.level, rng = rng },
						RULES
					)
					for _, drop in report.dropped do
						if drop.kind == "item" then
							onGround += 1
						end
					end
					-- Il regagne parfois de l'expérience, avec les points qui vont avec.
					if turn % 3 == 0 then
						local result = curve.applyXp(
							data.level,
							data.xp,
							math.floor(curve.xpRequired(data.level) * rng())
						)
						data.level, data.xp = result.level, result.xp
						data.unspentPoints += result.levelsGained * PlayerDefaults.pointsPerLevel
					end
					expect(data.xp >= 0 and data.level >= 99).to.equal(true)
					expect(count(data.items) + onGround).to.equal(initial)
					local ok, reason = schema.validate(data)
					expect(reason).to.equal(nil)
					expect(ok).to.equal(true)
				end
			end
		)
	end)
end
