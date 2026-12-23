--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)

return function()
	describe("default", function()
		it("produit un profil valide à la version courante", function()
			local data = schema.default(1000)
			expect(data.schemaVersion).to.equal(schema.currentVersion)
			expect(schema.validate(data)).to.equal(true)
			expect(data.unspentPoints).to.equal(3)
			for _, name in PlayerDefaults.statNames do
				expect(data.stats[name]).to.equal(10)
			end
			expect(data.matchmaking.category).to.equal("cendre")
		end)
	end)

	describe("migrate", function()
		it("laisse intact un profil déjà à jour (sans l'altérer)", function()
			local data = schema.default(1000)
			data.ecus = 50
			local result, steps, err = schema.migrate(data, 2000)
			expect(err).to.equal(nil)
			expect(#steps).to.equal(0)
			expect(result.ecus).to.equal(50)
			expect(result).never.to.equal(data)
		end)

		it("migre un profil v0 (prototype) vers la version courante", function()
			local legacy = { Level = 5, Gold = 120, LastSeen = 777 }
			local result, steps, err = schema.migrate(legacy, 2000)
			expect(err).to.equal(nil)
			expect(steps[1]).to.equal("v0->v1")
			expect(result.level).to.equal(5)
			expect(result.ecus).to.equal(120)
			expect(result.lastSeen).to.equal(777)
			expect(result.unspentPoints).to.equal(15)
			expect(schema.validate(result)).to.equal(true)
			expect(legacy.Level).to.equal(5)
		end)

		it("donne les valeurs par défaut à un profil vierge", function()
			local result, _, err = schema.migrate({}, 2000)
			expect(err).to.equal(nil)
			expect(schema.validate(result)).to.equal(true)
		end)

		it(
			"migre un profil v1 vers la version courante : livres, date, points de départ",
			function()
				local v1 = schema.default(1000)
				v1.schemaVersion = 1
				v1.books = nil
				v1.classChangedAt = nil
				for name in v1.stats do
					v1.stats[name] = 0
				end
				local result, steps, err = schema.migrate(v1, 2000)
				expect(err).to.equal(nil)
				expect(steps[1]).to.equal("v1->v2")
				expect(steps[2]).to.equal("v2->v3")
				expect(steps[3]).to.equal("v3->v4")
				expect(steps[4]).to.equal("v4->v5")
				expect(steps[5]).to.equal("v5->v6")
				expect(steps[6]).to.equal("v6->v7")
				expect(steps[7]).to.equal("v7->v8")
				expect(steps[8]).to.equal("v8->v9")
				expect(steps[9]).to.equal("v9->v10")
				expect(steps[10]).to.equal("v10->v11")
				expect(#steps).to.equal(10)
				expect(result.schemaVersion).to.equal(11)
				expect(result.forgeLevel).to.equal(0)
				expect(next(result.items)).to.equal(nil)
				expect(result.introSeen).to.equal(false)
				expect(result.stats.Force).to.equal(10)
				expect(next(result.books)).to.equal(nil)
				expect(result.classChangedAt).to.equal(0)
				expect(schema.validate(result)).to.equal(true)
			end
		)

		it("ajoute 10 points de départ à un profil v2 déjà dépensé", function()
			local v2 = schema.default(1000)
			v2.schemaVersion = 2
			v2.level = 10
			v2.unspentPoints = 20
			for name in v2.stats do
				v2.stats[name] = 0
			end
			v2.stats.Force = 10
			local result = schema.migrate(v2, 2000)
			expect(result.stats.Force).to.equal(20)
			expect(result.stats.Agilite).to.equal(10)
			expect(schema.validate(result)).to.equal(true)
		end)

		it("migre un profil v0 par la chaîne v0 -> v1 -> v2 -> v3", function()
			local result, steps = schema.migrate({ Level = 2, Gold = 5 }, 10)
			expect(steps[1]).to.equal("v0->v1")
			expect(steps[2]).to.equal("v1->v2")
			expect(steps[3]).to.equal("v2->v3")
			expect(steps[4]).to.equal("v3->v4")
			expect(steps[5]).to.equal("v4->v5")
			expect(steps[6]).to.equal("v5->v6")
			expect(result.stats.Esprit).to.equal(10)
			expect(schema.validate(result)).to.equal(true)
		end)

		it("refuse un profil écrit par une version plus récente", function()
			local result, _, err = schema.migrate({ schemaVersion = 99 }, 2000)
			expect(result).to.equal(nil)
			expect(string.find(err, "newer", 1, true)).to.be.ok()
		end)

		it("refuse une version invalide et une donnée non table", function()
			expect(select(1, schema.migrate({ schemaVersion = -1, level = 3 }, 0))).to.equal(nil)
			expect(select(1, schema.migrate({ schemaVersion = 1.5, level = 3 }, 0))).to.equal(nil)
			expect(select(1, schema.migrate("texte", 0))).to.equal(nil)
		end)

		it("ignore des valeurs v0 corrompues sans planter", function()
			local result, _, err = schema.migrate({ Level = -4, Gold = "beaucoup" }, 5)
			expect(err).to.equal(nil)
			expect(result.level).to.equal(1)
			expect(result.ecus).to.equal(0)
		end)

		it(
			"migre un profil v5 seul vers la version courante : compétences, consommables, champs v7",
			function()
				local v5 = schema.default(1000)
				v5.schemaVersion = 5
				v5.skills = nil
				v5.consumables = nil
				local result, steps, err = schema.migrate(v5, 2000)
				expect(err).to.equal(nil)
				expect(#steps).to.equal(6)
				expect(steps[1]).to.equal("v5->v6")
				expect(steps[2]).to.equal("v6->v7")
				expect(steps[3]).to.equal("v7->v8")
				expect(steps[4]).to.equal("v8->v9")
				expect(steps[5]).to.equal("v9->v10")
				expect(steps[6]).to.equal("v10->v11")
				expect(next(result.skills)).to.equal(nil)
				expect(next(result.consumables)).to.equal(nil)
				expect(result.schemaVersion).to.equal(11)
				expect(schema.validate(result)).to.equal(true)
			end
		)
	end)

	describe("validate", function()
		it("refuse un écu NaN ou infini (une valeur corrompue bloque le profil)", function()
			local data = schema.default(0)
			data.ecus = 0 / 0
			expect(schema.validate(data)).to.equal(false)
			data.ecus = math.huge
			expect(schema.validate(data)).to.equal(false)
		end)

		it("refuse un total de points incohérent", function()
			local data = schema.default(0)
			data.unspentPoints = 2
			local ok, reason = schema.validate(data)
			expect(ok).to.equal(false)
			expect(reason).to.equal("inconsistent point total")
		end)

		it("refuse un niveau 30 avec plus de 60 % des points dans une stat", function()
			local data = schema.default(0)
			data.level = 30
			-- Total 150 ; plafond 90 ; 91 points dans Force le dépasse.
			data.stats.Force = 91
			data.unspentPoints = 9
			local ok, reason = schema.validate(data)
			expect(ok).to.equal(false)
			expect(string.find(reason, "cap", 1, true)).to.be.ok()
		end)

		it("accepte exactement 60 % des points dans une stat", function()
			local data = schema.default(0)
			data.level = 30
			data.stats.Force = 90
			data.unspentPoints = 10
			expect(schema.validate(data)).to.equal(true)
		end)

		it("accepte une classe avec son livre équipé", function()
			local data = schema.default(0)
			data.classId = "epeiste"
			data.books = { b1 = { classId = "epeiste", state = "equipped" } }
			expect(schema.validate(data)).to.equal(true)
		end)

		it(
			"refuse deux livres de la même classe, une classe inconnue et un équipement incohérent",
			function()
				local twice = schema.default(0)
				twice.books = {
					a = { classId = "epeiste", state = "free" },
					b = { classId = "epeiste", state = "free" },
				}
				expect(select(2, schema.validate(twice))).to.equal("duplicate class book")
				local unknown = schema.default(0)
				unknown.classId = "inconnue"
				expect(schema.validate(unknown)).to.equal(false)
				local mismatch = schema.default(0)
				mismatch.classId = "archer"
				mismatch.books = { a = { classId = "epeiste", state = "equipped" } }
				expect(schema.validate(mismatch)).to.equal(false)
				local noBook = schema.default(0)
				noBook.classId = "archer"
				expect(select(2, schema.validate(noBook))).to.equal("class without equipped book")
				local orphan = schema.default(0)
				orphan.books = { a = { classId = "archer", state = "equipped" } }
				expect(schema.validate(orphan)).to.equal(false)
			end
		)

		it("refuse les types invalides", function()
			local data = schema.default(0)
			data.ecus = -1
			expect(schema.validate(data)).to.equal(false)
			data.ecus = 1.5
			expect(schema.validate(data)).to.equal(false)
			expect(schema.validate(nil)).to.equal(false)
		end)

		it("plafonne le nombre d'objets sans toucher un profil plausible", function()
			expect(DataSchema.MAX_ITEMS >= 2000).to.equal(true)
			local function fill(count)
				local data = schema.default(0)
				for i = 1, count do
					data.items["id" .. i] = {
						defId = "epee_001",
						itemLevel = 1,
						rarity = "commun",
						power = 1,
						damaged = false,
					}
				end
				return data
			end
			expect(schema.validate(fill(500))).to.equal(true)
			expect(schema.validate(fill(DataSchema.MAX_ITEMS))).to.equal(true)
			local ok, reason = schema.validate(fill(DataSchema.MAX_ITEMS + 1))
			expect(ok).to.equal(false)
			expect(reason).to.equal("too many items")
		end)
	end)
end
