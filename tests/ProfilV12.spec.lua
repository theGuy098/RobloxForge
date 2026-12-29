--!nocheck
-- Profil version 12 : migration sans effet, plafonds, lots d'objets tombés et objets en attente.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local DeathDrops = Loader.load("logic", "DeathDrops")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)
local LIMITS = DataSchema.LIMITS

local function item()
	return { defId = "epee", itemLevel = 1, rarity = "commun", power = 1, damaged = false }
end

local function fill(data, count)
	for i = 1, count do
		data.items[string.format("i%05d", i)] = item()
	end
end

local function lot(goods)
	return { id = "l1", killer = 2, at = 100, goods = goods }
end

local function good(uid)
	return { kind = "item", id = uid, count = 1, item = item() }
end

return function()
	local function loaded(data)
		local migrated = schema.migrate(data, 2000)
		local repaired, repairs = DataHealth.repair(migrated, PlayerDefaults)
		local ok, reason = schema.validate(repaired)
		expect(reason).to.equal(nil)
		expect(ok).to.equal(true)
		return repaired, repairs
	end

	describe("migration v11 vers v12", function()
		it("ajoute l'arbre et ne change rien d'autre", function()
			local old = schema.default(1000)
			old.schemaVersion = 11
			old.arbre = nil
			old.ecus = 500
			old.level = 10
			old.stats.Force = 25
			old.unspentPoints = 15
			local migrated, steps = schema.migrate(old, 2000)
			expect(#steps).to.equal(1)
			expect(steps[1]).to.equal("v11->v12")
			expect(migrated.arbre.converti).to.equal(false)
			expect(next(migrated.arbre.noeuds)).to.equal(nil)
			expect(migrated.arbre.anciennesStats).to.equal(nil)
			expect(migrated.stats.Force).to.equal(25)
			expect(migrated.unspentPoints).to.equal(15)
			expect(migrated.ecus).to.equal(500)
			local _, repairs = loaded(old)
			expect(#repairs).to.equal(0)
		end)

		it("un profil neuf est en version 12", function()
			local data = schema.default(1000)
			expect(schema.currentVersion).to.equal(12)
			expect(data.arbre.converti).to.equal(false)
		end)

		it("garde la règle exacte des points tant que non converti", function()
			local data = schema.default(1000)
			data.unspentPoints = 0
			expect(schema.validate(data)).to.equal(false)
		end)
	end)

	describe("plafonds", function()
		it("ramène écus, matériaux et consommables trop hauts au plafond, sans refus", function()
			local data = schema.default(1000)
			data.ecus = 5e12
			data.materials = { fer_brut = 2e9 }
			data.consumables = { potion = 2e9 }
			expect(schema.validate(data)).to.equal(false)
			local repaired = loaded(data)
			expect(repaired.ecus).to.equal(LIMITS.counter)
			expect(repaired.materials.fer_brut).to.equal(LIMITS.counter)
			expect(repaired.consumables.potion).to.equal(LIMITS.counter)
		end)

		it("un sac qui déborde avec les coffres passe en attente, sans rien effacer", function()
			local data = schema.default(1000)
			fill(data, DataSchema.MAX_ITEMS)
			data.equippedWeaponId = "i02000"
			data.townStorage.val_daube =
				{ materials = {}, consumables = {}, items = { v1 = item(), v2 = item() } }
			local repaired, repairs = loaded(data)
			expect(#repairs > 0).to.equal(true)
			expect(DataSchema.bagCount(repaired)).to.equal(DataSchema.MAX_ITEMS)
			expect(repaired.items.i02000 ~= nil).to.equal(true)
			local waiting = 0
			for uid in repaired.attente.items do
				expect(repaired.items[uid]).to.equal(nil)
				waiting += 1
			end
			expect(waiting).to.equal(2)
		end)

		it("rend les objets en attente dès qu'il y a de la place, une seule fois", function()
			local data = schema.default(1000)
			fill(data, DataSchema.MAX_ITEMS - 1)
			expect(DeathDrops.hold(data, "a1", item())).to.equal(true)
			expect(DeathDrops.hold(data, "a2", item())).to.equal(true)
			expect(DeathDrops.hold(data, "a1", item())).to.equal(false)
			expect(schema.validate(data)).to.equal(true)
			expect(DeathDrops.release(data)).to.equal(1)
			expect(data.items.a1 ~= nil).to.equal(true)
			expect(data.attente.items.a1).to.equal(nil)
			expect(DeathDrops.release(data)).to.equal(0)
			data.items.i00001 = nil
			expect(DeathDrops.release(data)).to.equal(1)
			expect(data.attente).to.equal(nil)
		end)

		it("refuse de mettre en attente au-delà de la limite", function()
			local data = schema.default(1000)
			for i = 1, LIMITS.waiting do
				expect(DeathDrops.hold(data, "a" .. i, item())).to.equal(true)
			end
			expect(DeathDrops.hold(data, "trop", item())).to.equal(false)
		end)
	end)

	describe("anciens profils au-dessus des plafonds", function()
		it("v1 à v11 : écus et matériaux ramenés au plafond, jamais refusés", function()
			for version = 1, 11 do
				local old = schema.default(1000)
				old.schemaVersion = version
				old.arbre = nil
				old.ecus = 5e12
				old.materials = { fer_brut = 2e9 }
				old.consumables = { potion = 2e9 }
				local repaired = loaded(old)
				expect(repaired.ecus).to.equal(LIMITS.counter)
				expect(repaired.materials.fer_brut).to.equal(LIMITS.counter)
				expect(repaired.consumables.potion).to.equal(LIMITS.counter)
			end
			expect(loaded({ Level = 3, Gold = 5e12 }).ecus).to.equal(LIMITS.counter)
		end)
	end)

	describe("qualité d'un objet", function()
		it("facultative, entière de 0 à 100", function()
			local data = schema.default(1000)
			data.items.a1 = item()
			for _, value in { 0, 57, 100 } do
				data.items.a1.quality = value
				expect(schema.validate(data)).to.equal(true)
				expect(#select(2, loaded(data))).to.equal(0)
			end
			for bad, fixed in { [101] = 100, [-1] = 0, [57.9] = 57, x = 0 } do
				data.items.a1.quality = bad
				expect(schema.validate(data)).to.equal(false)
				expect(loaded(data).items.a1.quality).to.equal(fixed)
			end
		end)
	end)

	describe("lots d'objets tombés", function()
		it("accepte un lot sain et le compte", function()
			local data = schema.default(1000)
			data.crime.fallen = { l1 = lot({ good("x1") }) }
			local _, repairs = loaded(data)
			expect(#repairs).to.equal(0)
			local many = {}
			for i = 1, LIMITS.outsideItems + 1 do
				many[i] = good("x" .. i)
			end
			data.crime.fallen = { l1 = lot(many) }
			expect(select(2, schema.validate(data))).to.equal("too many items outside the bag")
		end)

		it(
			"retire ce qui est illisible et les copies, ramène les quantités au plafond",
			function()
				local data = schema.default(1000)
				data.items.a1 = item()
				data.crime.fallen = {
					l1 = lot({
						good("a1"),
						good("x1"),
						{ kind = "material", id = "fer_brut", count = 9e12 },
						{ kind = "poney", id = "p", count = 1 },
						{ kind = "item", id = "x2", count = 1 },
					}),
					l2 = "boum",
				}
				expect(schema.validate(data)).to.equal(false)
				local repaired, repairs = loaded(data)
				expect(#repairs > 0).to.equal(true)
				local goods = repaired.crime.fallen.l1.goods
				expect(#goods).to.equal(2)
				expect(goods[1].id).to.equal("x1")
				expect(goods[2].count).to.equal(LIMITS.counter)
				expect(repaired.crime.fallen.l2).to.equal(nil)
				expect(repaired.items.a1 ~= nil).to.equal(true)
			end
		)

		it("sac plein : l'objet reste dans le lot", function()
			local data = schema.default(1000)
			fill(data, DataSchema.MAX_ITEMS)
			data.crime.fallen = { l1 = lot({ good("x1") }) }
			expect(DeathDrops.giveBack(data)).to.equal(0)
			expect(data.items.x1).to.equal(nil)
			expect(#data.crime.fallen.l1.goods).to.equal(1)
			data.items.i00001 = nil
			expect(DeathDrops.giveBack(data)).to.equal(1)
			expect(data.items.x1 ~= nil).to.equal(true)
			expect(schema.validate(data)).to.equal(true)
		end)

		it("un livre de classe inconnue reste dans le lot", function()
			local data = schema.default(1000)
			data.crime.fallen = {
				l1 = lot({
					{
						kind = "book",
						id = "b1",
						count = 1,
						book = { classId = "disparue", state = "free" },
					},
				}),
			}
			expect(schema.validate(data)).to.equal(true)
			expect(DeathDrops.giveBack(data)).to.equal(0)
			expect(data.books.b1).to.equal(nil)
			expect(schema.validate(data)).to.equal(true)
		end)

		it("retire avec une note ce que le schéma refuserait, hors du sac", function()
			local long = string.rep("r", 65)
			local data = schema.default(1000)
			local a, b, c = good("x1"), good("x2"), good("x3")
			a.item.rarity = long
			b.item.defId = long
			c.item.rarity = long
			data.crime.fallen = { l1 = lot({ a, b }) }
			data.attente = {
				items = { x3 = c.item, [long] = item() },
				books = { [long] = { classId = PlayerDefaults.classIds[1], state = "free" } },
			}
			local repaired, repairs = loaded(data)
			expect(#repairs >= 5).to.equal(true)
			expect(#repaired.crime.fallen.l1.goods).to.equal(0)
			expect(next(repaired.attente.items)).to.equal(nil)
			expect(next(repaired.attente.books)).to.equal(nil)
		end)

		it("un livre racheté entre-temps ne fait pas refuser le profil", function()
			local data = schema.default(1000)
			local class = PlayerDefaults.classIds[1]
			data.books = { b1 = { classId = class, state = "free" } }
			data.crime.fallen = {
				l1 = lot({
					{
						kind = "book",
						id = "b2",
						count = 1,
						book = { classId = class, state = "free" },
					},
				}),
			}
			expect(DeathDrops.giveBack(data)).to.equal(0)
			expect(schema.validate(data)).to.equal(true)
			-- Profil déjà abîmé par une ancienne version : le doublon est mis de côté, pas effacé.
			data.books.b2 = { classId = class, state = "free" }
			local repaired = loaded(data)
			expect(repaired.books.b1 ~= nil).to.equal(true)
			expect(repaired.books.b2).to.equal(nil)
			expect(repaired.attente.books.b2.classId).to.equal(class)
		end)
	end)
end
