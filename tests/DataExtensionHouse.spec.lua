--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local HousePlan = Loader.load("logic", "HousePlan")
local HouseData = Loader.load("data", "HouseData")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)
local LIMITS = DataSchema.LIMITS

-- Champs ajoutés par la version 8 : un profil v7 ne les possède pas.
local HOUSE_KEYS = { "house", "storage" }

-- Profil écrit par la version 7 : le profil par défaut, sans les champs de la version 8.
local function legacyV7()
	local data = schema.default(1000)
	for _, key in HOUSE_KEYS do
		data[key] = nil
	end
	data.schemaVersion = 7
	return data
end

-- Plan de maison non vide, construit par HousePlan : la première pose valide de la pièce de base.
local function placedHouse(): string
	local layout = HousePlan.empty(1)
	local itemId = HouseData.items[1].id
	for x = 0, 19 do
		for z = 0, 19 do
			local nextLayout = HousePlan.place(layout, itemId, { x = x, z = z }, 0)
			if nextLayout ~= nil then
				return HousePlan.encode(nextLayout)
			end
		end
	end
	error("aucune pose valide pour le premier meuble du catalogue")
end

return function()
	describe("version 8 : maison et coffre", function()
		it(
			"la version courante est 10 et un profil neuf a une maison vide et un coffre vide",
			function()
				expect(schema.currentVersion).to.equal(12)
				local data = schema.default(1000)
				expect(data.house).to.equal("1")
				expect(next(data.storage)).to.equal(nil)
				expect(schema.validate(data)).to.equal(true)
			end
		)

		it(
			"la maison vide par défaut est exactement HousePlan.encode(HousePlan.empty(1))",
			function()
				expect(HousePlan.encode(HousePlan.empty(1))).to.equal(schema.default(0).house)
			end
		)

		it("migre un profil vide vers une maison vide et un coffre vide", function()
			local result, steps, err = schema.migrate({}, 2000)
			expect(err).to.equal(nil)
			expect(#steps).to.equal(0)
			expect(result.house).to.equal("1")
			expect(next(result.storage)).to.equal(nil)
			expect(schema.validate(result)).to.equal(true)
		end)

		it(
			"migre un profil v7 : étapes v7->v8, v8->v9 jusqu'à v11, maison vide et coffre vide ajoutés",
			function()
				local result, steps, err = schema.migrate(legacyV7(), 2000)
				expect(err).to.equal(nil)
				expect(#steps).to.equal(5)
				expect(steps[1]).to.equal("v7->v8")
				expect(steps[2]).to.equal("v8->v9")
				expect(steps[3]).to.equal("v9->v10")
				expect(steps[4]).to.equal("v10->v11")
				expect(steps[5]).to.equal("v11->v12")
				expect(result.schemaVersion).to.equal(12)
				expect(result.house).to.equal("1")
				expect(next(result.storage)).to.equal(nil)
				expect(schema.validate(result)).to.equal(true)
			end
		)

		it("ne touche à aucun champ v7 lors de la migration vers la version 8", function()
			local before = legacyV7()
			before.ecus = 421
			before.lootPity = { commun = 3 }
			local result = schema.migrate(before, 2000)
			expect(result.ecus).to.equal(421)
			expect(result.lootPity.commun).to.equal(3)
			expect(result.dailyReward.streak).to.equal(before.dailyReward.streak)
		end)

		it("ne réécrit jamais une maison déjà posée lors de la migration", function()
			local v7 = legacyV7()
			v7.house = placedHouse()
			v7.storage = nil
			local result, steps = schema.migrate(v7, 2000)
			expect(#steps).to.equal(5)
			expect(result.house).to.equal(v7.house)
			expect(result.house ~= "1").to.equal(true)
		end)

		it("ne réécrit jamais un coffre déjà rempli lors de la migration", function()
			local v7 = legacyV7()
			v7.storage = { planche_cendre = 12 }
			v7.house = nil
			local result = schema.migrate(v7, 2000)
			expect(result.townStorage.val_daube.materials.planche_cendre).to.equal(12)
		end)

		it("migre deux fois sans nouvelle étape une fois à jour", function()
			local once = schema.migrate(legacyV7(), 2000)
			local twice, steps = schema.migrate(once, 2000)
			expect(#steps).to.equal(0)
			expect(twice.house).to.equal("1")
		end)

		it("valide une maison posée avec un coffre rempli", function()
			local data = schema.default(1000)
			data.house = placedHouse()
			data.storage = { planche_cendre = 40, fer_brut = 7 }
			expect(schema.validate(data)).to.equal(true)
		end)

		it("refuse un profil v8 auquel il manque la maison ou le coffre", function()
			local noHouse = schema.default(1000)
			noHouse.house = nil
			local ok, reason = schema.validate(noHouse)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid house")

			local noStorage = schema.default(1000)
			noStorage.storage = nil
			ok, reason = schema.validate(noStorage)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid storage")
		end)

		it("refuse une maison dont le texte n'a pas la forme d'un plan", function()
			local bad = { "", "abc", ";1,2,3,0", 5, string.rep("1", LIMITS.houseText + 1) }
			for _, text in bad do
				local data = schema.default(1000)
				data.house = text
				local ok, reason = schema.validate(data)
				expect(ok).to.equal(false)
				expect(reason).to.equal("invalid house")
			end
		end)

		it("accepte une maison exactement à la limite de taille", function()
			expect(DataSchema.isHouse("1" .. string.rep(";", LIMITS.houseText - 1))).to.equal(true)
		end)

		it("refuse un coffre au-delà de la limite d'entrées", function()
			local data = schema.default(1000)
			data.storage = {}
			for i = 1, LIMITS.storageEntries + 1 do
				data.storage["objet_" .. i] = 1
			end
			local ok, reason = schema.validate(data)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid storage")
		end)

		it("accepte un coffre exactement à la limite d'entrées", function()
			local data = schema.default(1000)
			data.storage = {}
			for i = 1, LIMITS.storageEntries do
				data.storage["objet_" .. i] = i
			end
			expect(schema.validate(data)).to.equal(true)
		end)

		it("refuse un coffre dont une quantité est négative, fractionnaire ou infinie", function()
			for _, count in { -1, 1.5, math.huge, 0 / 0 } do
				local data = schema.default(1000)
				data.storage = { planche_cendre = count }
				expect(schema.validate(data)).to.equal(false)
			end
		end)

		it("refuse un coffre dont une clé est vide ou trop longue", function()
			local tooLong = string.rep("a", LIMITS.idLength + 1)
			for _, key in { "", tooLong } do
				local data = schema.default(1000)
				data.storage = { [key] = 1 }
				expect(schema.validate(data)).to.equal(false)
			end
		end)
	end)

	describe("réparation de la maison et du coffre", function()
		it("ne signale aucune réparation pour une maison et un coffre sains", function()
			local data = schema.default(1000)
			data.house = placedHouse()
			data.storage = { planche_cendre = 3 }
			expect(DataHealth.inspect(data).ok).to.equal(true)
			local _, repairs = DataHealth.repair(data)
			expect(#repairs).to.equal(0)
		end)

		it("signale une maison illisible sans la remplacer par une maison vide", function()
			local data = schema.default(1000)
			data.house = 12
			expect(DataHealth.inspect(data).ok).to.equal(false)
			local repaired, repairs = DataHealth.repair(data)
			expect(repaired.house).to.equal(12)
			expect(#repairs).to.equal(0)
			expect(schema.validate(repaired)).to.equal(false)
		end)

		it("signale une maison vide (chaîne) comme non réparable", function()
			local data = schema.default(1000)
			data.house = ""
			local repaired = DataHealth.repair(data)
			expect(repaired.house).to.equal("")
			expect(DataHealth.inspect(data).ok).to.equal(false)
		end)

		it("arrondit une quantité de coffre fractionnaire vers le bas", function()
			local data = schema.default(1000)
			data.storage = { planche_cendre = 7.9 }
			local repaired, repairs = DataHealth.repair(data)
			expect(repaired.storage.planche_cendre).to.equal(7)
			expect(#repairs).to.equal(1)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it("ramène une quantité négative du coffre à zéro sans retirer la clé", function()
			local data = schema.default(1000)
			data.storage = { planche_cendre = -5 }
			local repaired = DataHealth.repair(data)
			expect(repaired.storage.planche_cendre).to.equal(0)
			expect(repaired.storage.planche_cendre ~= nil).to.equal(true)
		end)

		it("ne remet jamais à zéro une quantité du coffre impossible, et la signale", function()
			local data = schema.default(1000)
			data.storage = { planche_cendre = 0 / 0 }
			local repaired = DataHealth.repair(data)
			local value = repaired.storage.planche_cendre
			expect(value ~= value).to.equal(true)
			expect(DataHealth.inspect(data).ok).to.equal(false)
		end)

		it("signale un coffre trop grand sans en retirer d'entrées", function()
			local data = schema.default(1000)
			data.storage = {}
			for i = 1, LIMITS.storageEntries + 1 do
				data.storage["objet_" .. i] = 1
			end
			local repaired = DataHealth.repair(data)
			local count = 0
			for _ in repaired.storage do
				count += 1
			end
			expect(count).to.equal(LIMITS.storageEntries + 1)
			expect(DataHealth.inspect(data).ok).to.equal(false)
		end)

		it("signale une clé de coffre trop longue sans la retirer", function()
			local data = schema.default(1000)
			local tooLong = string.rep("b", LIMITS.idLength + 1)
			data.storage = { [tooLong] = 4 }
			local repaired = DataHealth.repair(data)
			expect(repaired.storage[tooLong]).to.equal(4)
			expect(DataHealth.inspect(data).ok).to.equal(false)
		end)

		it("ne modifie jamais le profil analysé", function()
			local data = schema.default(1000)
			data.storage = { planche_cendre = 7.5 }
			DataHealth.inspect(data)
			DataHealth.repair(data)
			expect(data.storage.planche_cendre).to.equal(7.5)
		end)

		it("répare un profil v7 migré vers la version 8 de façon idempotente", function()
			local migrated = schema.migrate(legacyV7(), 2000)
			migrated.storage = { fer_brut = 2.5 }
			local once = DataHealth.repair(migrated)
			local twice, repairs = DataHealth.repair(once)
			expect(#repairs).to.equal(0)
			expect(twice.storage.fer_brut).to.equal(2)
			expect(schema.validate(twice)).to.equal(true)
		end)
	end)
end
