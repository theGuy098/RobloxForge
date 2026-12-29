--!nocheck
-- Profil version 11 (PD §24.2) : migration sans perte, bornes strictes, réparation, taille maximale.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)
local LIMITS = DataSchema.LIMITS

local NEW_KEYS = {
	"storyFlags",
	"mark",
	"factions",
	"friendship",
	"townStorage",
	"crime",
	"mentor",
	"guildId",
	"pages",
	"collection",
}

local function item(extra)
	local it = { defId = "epee", itemLevel = 10, rarity = "rare", power = 33, damaged = false }
	for key, value in extra or {} do
		it[key] = value
	end
	return it
end

-- Profil tel qu'écrit par une ancienne version, avec des acquis à ne pas perdre.
local function legacy(version)
	local data = schema.default(1000)
	for _, key in NEW_KEYS do
		data[key] = nil
	end
	data.settings.options = nil
	data.schemaVersion = version
	data.ecus = 777
	data.items = { a1 = item(), a2 = item({ damaged = true }) }
	data.materials = { fer_brut = 5, ["fer_brut@rare"] = 2 }
	data.house = "2;table,1,1,0"
	data.storage = { planche_cendre = 12, ["fer_brut@rare"] = 3 }
	if version < 10 then
		data.specialization = nil
	end
	if version < 9 then
		data.dialogueRewarded = nil
	end
	if version < 8 then
		data.house = nil
		data.storage = nil
	end
	if version < 7 then
		for key in DataSchema.extensionDefaults() do
			data[key] = nil
		end
	end
	if version < 6 then
		data.skills = nil
		data.consumables = nil
	end
	if version < 5 then
		data.forgeLevel = nil
		data.forgeXp = nil
		data.materials = nil
		data.items = nil
	end
	if version < 3 then
		for name in data.stats do
			data.stats[name] = 0
		end
	end
	if version < 2 then
		data.books = nil
		data.classChangedAt = nil
	end
	return data
end

local function encodedSize(value)
	local kind = type(value)
	if kind == "string" then
		return #value + 2
	elseif kind == "table" then
		local size = 2
		for key, entry in value do
			size += #tostring(key) + 4 + encodedSize(entry)
		end
		return size
	end
	return #tostring(value)
end

local function full()
	local data = schema.default(1000)
	data.items = {
		a1 = item({
			durability = 40,
			smithName = "Kaïn",
			givenName = "Dernière Lueur",
			history = { "f|Kaïn|12" },
			upgrade = 7,
			storyItem = false,
		}),
	}
	data.storyFlags = { lanterne = "famille" }
	data.mark = { design = 3, shards = 2, hidden = true }
	data.factions =
		{ public = "enclumes", hidden = "passeurs", ranks = { enclumes = 4 }, suspicion = 20 }
	data.friendship = { val_daube_forgeron = 4 }
	data.townStorage = {
		val_daube = { materials = { fer_brut = 3 }, consumables = {}, items = { b1 = item() } },
	}
	data.crime = { state = "criminel", bounty = 500, sentence = 60 }
	data.mentor = { master = 12, apprentices = { 13, 14 }, techniques = { "feu_de_seve" } }
	data.guildId = "g1"
	data.lastSafe = { x = 1, y = 2, z = 3, place = "val_daube" }
	data.pages = { eau = true }
	data.collection = { fer_brut = true }
	data.settings.options = { gestes_courts = true, secousse = 0.5, theme = "encre" }
	return data
end

return function()
	describe("profil v11 : migration", function()
		it("un profil neuf a tous les champs et se valide", function()
			local data = schema.default(1000)
			expect(schema.currentVersion).to.equal(12)
			for _, key in NEW_KEYS do
				expect(data[key] ~= nil).to.equal(true)
			end
			expect(data.lastSafe).to.equal(nil)
			expect(schema.validate(data)).to.equal(true)
		end)

		it("migre les versions 1, 5, 9 et 10 sans aucune perte", function()
			for _, version in { 1, 5, 9, 10 } do
				local old = legacy(version)
				local migrated, steps, err = schema.migrate(old, 2000)
				expect(err).to.equal(nil)
				expect(table.find(steps, "v10->v11") ~= nil).to.equal(true)
				local repaired, repairs = DataHealth.repair(migrated)
				expect(#repairs).to.equal(0)
				local ok, reason = schema.validate(repaired)
				expect(reason).to.equal(nil)
				expect(ok).to.equal(true)
				expect(repaired.ecus).to.equal(777)
				if version >= 5 then
					expect(repaired.items.a1.power).to.equal(33)
					expect(repaired.items.a2.damaged).to.equal(true)
					expect(repaired.materials["fer_brut@rare"]).to.equal(2)
				end
				if version >= 8 then
					expect(repaired.house).to.equal(old.house)
					local vault = repaired.townStorage.val_daube
					expect(vault.materials.planche_cendre).to.equal(12)
					expect(vault.materials["fer_brut@rare"]).to.equal(3)
					expect(next(repaired.storage)).to.equal(nil)
				end
			end
		end)

		it("ne modifie pas le profil reçu et ne recommence pas", function()
			local old = legacy(10)
			local once = schema.migrate(old, 2000)
			expect(old.storage.planche_cendre).to.equal(12)
			local twice, steps = schema.migrate(once, 2000)
			expect(#steps).to.equal(0)
			expect(twice.townStorage.val_daube.materials.planche_cendre).to.equal(12)
		end)

		it("additionne avec un coffre de ville déjà présent", function()
			local old = legacy(10)
			old.townStorage = {
				val_daube = { materials = { planche_cendre = 1 }, consumables = {}, items = {} },
			}
			local migrated = schema.migrate(old, 2000)
			expect(migrated.townStorage.val_daube.materials.planche_cendre).to.equal(13)
		end)

		it("un profil abîmé est réparé sans rien offrir", function()
			local old = legacy(10)
			old.items.a1.durability = 0 / 0
			old.items.a1.upgrade = 99
			old.items.a1.smithName = 12
			old.items.a1.history = { "ok|1", 5, string.rep("x", 200) }
			old.items.a2 = "cassé"
			old.storage.planche_cendre = -4
			local migrated = schema.migrate(old, 2000)
			local repaired = DataHealth.repair(migrated)
			expect(schema.validate(repaired)).to.equal(true)
			local a1 = repaired.items.a1
			expect(a1.durability).to.equal(0)
			expect(a1.upgrade).to.equal(10)
			expect(a1.smithName).to.equal(nil)
			expect(#a1.history).to.equal(1)
			expect(repaired.items.a2).to.equal(nil)
			expect(repaired.townStorage.val_daube.materials.planche_cendre).to.equal(0)
		end)

		it("un coffre illisible n'est jamais effacé : le profil est refusé", function()
			local old = legacy(10)
			old.storage = "boum"
			local repaired = DataHealth.repair((schema.migrate(old, 2000)))
			expect(repaired.storage).to.equal("boum")
			expect(schema.validate(repaired)).to.equal(false)
		end)
	end)

	describe("profil v11 : bornes", function()
		it("accepte un profil rempli", function()
			local ok, reason = schema.validate(full())
			expect(reason).to.equal(nil)
			expect(ok).to.equal(true)
			expect(DataHealth.inspect(full()).ok).to.equal(true)
		end)

		it("refuse chaque valeur hors bornes", function()
			local breakers = {
				function(d)
					d.items.a1.durability = 101
				end,
				function(d)
					d.items.a1.durability = 4.5
				end,
				function(d)
					d.items.a1.upgrade = 11
				end,
				function(d)
					d.items.a1.smithName = ""
				end,
				function(d)
					d.items.a1.givenName = string.rep("n", LIMITS.nameBytes + 1)
				end,
				function(d)
					d.items.a1.history = table.create(13, "f|a|1")
				end,
				function(d)
					d.items.a1.history = { string.rep("h", 65) }
				end,
				function(d)
					d.items.a1.storyItem = "oui"
				end,
				function(d)
					d.items.a1.power = 0 / 0
				end,
				function(d)
					d.storyFlags.lanterne = 3
				end,
				function(d)
					d.mark.design = 7
				end,
				function(d)
					d.factions.suspicion = 101
				end,
				function(d)
					d.factions.ranks.enclumes = 6
				end,
				function(d)
					d.friendship.val_daube_forgeron = 5
				end,
				function(d)
					d.crime.state = "libre"
				end,
				function(d)
					d.crime.bounty = -1
				end,
				function(d)
					d.mentor.apprentices = { 1, 2, 3 }
				end,
				function(d)
					d.guildId = false
				end,
				function(d)
					d.lastSafe.x = math.huge
				end,
				function(d)
					d.pages.eau = 1
				end,
				function(d)
					d.collection = { [string.rep("c", 65)] = true }
				end,
				function(d)
					d.settings.options.gros = string.rep("o", 65)
				end,
				function(d)
					d.townStorage.val_daube.materials.fer_brut = -1
				end,
				function(d)
					d.townStorage.val_daube.items.a1 = item()
				end,
				function(d)
					d.townStorage.val_daube = { materials = {} }
				end,
			}
			for index, breaker in breakers do
				local data = full()
				breaker(data)
				expect(`{index}:{schema.validate(data)}`).to.equal(`{index}:false`)
				-- La réparation ne plante jamais sur ces valeurs.
				DataHealth.repair(data)
			end
		end)

		it("répare les champs de confort et garde les acquis", function()
			local data = full()
			data.mark = "x"
			data.factions.suspicion = 500
			data.friendship.val_daube_forgeron = 99
			data.crime.state = "?"
			data.lastSafe = { x = 0 / 0 }
			data.mentor.apprentices = { 1, 2, 3 }
			data.pages.eau = "oui"
			data.townStorage.val_daube.items.a1 = item()
			local repaired = DataHealth.repair(data)
			expect(schema.validate(repaired)).to.equal(true)
			expect(repaired.friendship.val_daube_forgeron).to.equal(4)
			expect(repaired.pages.eau).to.equal(true)
			expect(repaired.townStorage.val_daube.items.a1).to.equal(nil)
			expect(repaired.townStorage.val_daube.items.b1 ~= nil).to.equal(true)
		end)

		it("compte ensemble les objets du sac et des coffres", function()
			local data = schema.default(1000)
			for i = 1, DataSchema.MAX_ITEMS do
				data.items["i" .. i] = item()
			end
			expect(schema.validate(data)).to.equal(true)
			data.townStorage.val_daube =
				{ materials = {}, consumables = {}, items = { z = item() } }
			local ok, reason = schema.validate(data)
			expect(ok).to.equal(false)
			expect(reason).to.equal("too many items")
		end)

		it("le profil le plus lourd possible tient sous la limite DataStore de 4 Mo", function()
			local data = schema.default(1000)
			local line = string.rep("h", LIMITS.historyLineBytes)
			local name = string.rep("n", LIMITS.nameBytes)
			for i = 1, DataSchema.MAX_ITEMS do
				data.items[string.format("%036d", i)] = item({
					defId = string.rep("d", 40),
					durability = 100,
					upgrade = 10,
					smithName = name,
					givenName = name,
					history = table.create(LIMITS.historyLines, line),
					storyItem = false,
				})
			end
			for i = 1, LIMITS.collection do
				data.collection[string.format("%040d", i)] = true
			end
			expect(schema.validate(data)).to.equal(true)
			expect(encodedSize(data) < 4 * 1024 * 1024).to.equal(true)
		end)
	end)
end
