--!nocheck
local Loader = (require :: any)("./support/Loader")
local Coffres = Loader.load("logic", "Coffres")
local CoffresData = Loader.load("data", "CoffresData")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)
local TOWN = "val_daube"
local IRON = "material:fer_brut"

local function item(extra)
	local it = { defId = "epee", itemLevel = 1, rarity = "commun", power = 5, damaged = false }
	for k, v in extra or {} do
		it[k] = v
	end
	return it
end

local function profile()
	local data = schema.default(0)
	data.materials.fer_brut = 10
	data.consumables.potion = 3
	data.items.libre = item()
	data.items.arme = item()
	data.items.histoire = item({ storyItem = true })
	data.equippedWeaponId = "arme"
	data.books.livre = { classId = "marchand", state = "free" }
	return data
end

local function plenty()
	return 1000
end

local function deposit(data, key, quantity, rules)
	return Coffres.deposit(data, TOWN, TOWN, key, quantity, rules or CoffresData)
end

local function withdraw(data, key, quantity, room)
	return Coffres.withdraw(data, TOWN, TOWN, key, quantity, room or plenty)
end

-- Exemplaires d'un bien, sac et coffres réunis : ne doit jamais changer.
local function total(data, id)
	local n = (data.materials[id] or 0) + (if data.items[id] then 1 else 0)
	for _, vault in data.townStorage do
		n += (vault.materials[id] or 0) + (if vault.items[id] then 1 else 0)
	end
	return n
end

return function()
	describe("Coffres de ville", function()
		it("situe le joueur avec les positions de la carte", function()
			expect(Coffres.townAt(CoffresData.towns, -250, 7150)).to.equal("val_daube")
			expect(Coffres.townAt(CoffresData.towns, -1000, -1000)).to.equal("aureval")
			expect(Coffres.townAt(CoffresData.towns, 9000, 30000)).to.equal(nil)
		end)

		it("range et reprend sans rien créer ni perdre", function()
			local data = profile()
			expect((deposit(data, IRON, 4))).to.equal(true)
			expect((deposit(data, "item:libre", 1))).to.equal(true)
			expect(data.materials.fer_brut).to.equal(6)
			expect(data.items.libre).to.equal(nil)
			expect(total(data, "fer_brut")).to.equal(10)
			expect(total(data, "libre")).to.equal(1)
			expect((schema.validate(data))).to.equal(true)
			expect((withdraw(data, IRON, 4))).to.equal(true)
			expect((withdraw(data, "item:libre", 1))).to.equal(true)
			expect(data.materials.fer_brut).to.equal(10)
			expect(data.items.libre.defId).to.equal("epee")
			expect((schema.validate(data))).to.equal(true)
		end)

		it("un coffre par ville", function()
			local data = profile()
			deposit(data, IRON, 4)
			local ok, reason = Coffres.withdraw(data, "aureval", "aureval", IRON, 1, plenty)
			expect(ok).to.equal(false)
			expect(reason).to.equal("nothing_stored")
		end)

		it("un double appui ne duplique rien", function()
			local data = profile()
			expect((deposit(data, "item:libre", 1))).to.equal(true)
			expect((deposit(data, "item:libre", 1))).to.equal(false)
			expect((withdraw(data, "item:libre", 1))).to.equal(true)
			expect((withdraw(data, "item:libre", 1))).to.equal(false)
			expect((deposit(data, IRON, 10))).to.equal(true)
			expect((deposit(data, IRON, 10))).to.equal(false)
			expect((withdraw(data, IRON, 10))).to.equal(true)
			expect((withdraw(data, IRON, 10))).to.equal(false)
			expect(total(data, "fer_brut")).to.equal(10)
			expect(total(data, "libre")).to.equal(1)
		end)

		it("refuse les quantités absurdes sans rien changer", function()
			local data = profile()
			deposit(data, IRON, 5)
			for _, bad in { -1, 0, 0.5, 0 / 0, math.huge, "3", 11 } do
				expect((deposit(data, IRON, bad))).to.equal(false)
				expect((withdraw(data, IRON, bad))).to.equal(false)
			end
			expect((deposit(data, "item:libre", 2))).to.equal(false)
			expect(data.materials.fer_brut).to.equal(5)
			expect(data.townStorage[TOWN].materials.fer_brut).to.equal(5)
		end)

		it("refuse l'objet inconnu, le livre, l'équipé et l'objet d'histoire", function()
			local data = profile()
			local cases = {
				{ "material:rien", "missing_goods" },
				{ "item:rien", "missing_goods" },
				{ "licorne:1", "unknown_item" },
				{ "n'importe quoi", "unknown_item" },
				{ 12, "unknown_item" },
				{ "book:livre", "not_storable" },
				{ "item:arme", "equipped" },
				{ "item:histoire", "story_item" },
			}
			for _, case in cases do
				local ok, reason = deposit(data, case[1], 1)
				expect(ok).to.equal(false)
				expect(reason).to.equal(case[2])
			end
			expect(data.items.arme ~= nil).to.equal(true)
			expect(data.items.histoire ~= nil).to.equal(true)
			expect(next(data.townStorage)).to.equal(nil)
		end)

		it("refuse la ville où l'on n'est pas", function()
			local data = profile()
			for _, here in { "aureval", false } do
				local ok, reason = Coffres.deposit(data, TOWN, here or nil, IRON, 1, CoffresData)
				expect(ok).to.equal(false)
				expect(reason).to.equal("not_here")
				expect((Coffres.withdraw(data, TOWN, here or nil, IRON, 1, plenty))).to.equal(false)
			end
			expect((Coffres.deposit(data, "ailleurs", nil, IRON, 1, CoffresData))).to.equal(false)
			expect(data.materials.fer_brut).to.equal(10)
		end)

		it("la place est limitée", function()
			local data = profile()
			local rules = { slots = 2, stackMax = 4 }
			expect((deposit(data, IRON, 9, rules))).to.equal(false)
			expect((deposit(data, IRON, 8, rules))).to.equal(true)
			local ok, reason = deposit(data, "item:libre", 1, rules)
			expect(ok).to.equal(false)
			expect(reason).to.equal("vault_full")
			expect((deposit(data, "consumable:potion", 1, rules))).to.equal(false)
			expect(data.items.libre ~= nil).to.equal(true)
			expect(data.consumables.potion).to.equal(3)
		end)

		it("reprendre respecte le poids porté", function()
			local data = profile()
			deposit(data, IRON, 4)
			local ok, reason = withdraw(data, IRON, 4, function()
				return 3
			end)
			expect(ok).to.equal(false)
			expect(reason).to.equal("too_heavy")
			expect(data.townStorage[TOWN].materials.fer_brut).to.equal(4)
		end)

		it("les réglages tiennent dans les bornes du profil", function()
			expect(CoffresData.slots <= DataSchema.LIMITS.townItems).to.equal(true)
			expect(CoffresData.slots <= DataSchema.LIMITS.townStacks).to.equal(true)
			expect(#CoffresData.towns <= DataSchema.LIMITS.towns).to.equal(true)
		end)
	end)
end
