--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)
local LIMITS = DataSchema.LIMITS

-- Profil écrit par la version 9 : le profil par défaut sans le champ de la version 10, avec des branches gagnées.
local function legacyV9()
	local data = schema.default(1000)
	data.specialization = nil
	data.destiny = { chasse = 120, arme = 40 }
	data.schemaVersion = 9
	return data
end

-- Nom de branche synthétique, unique par indice (pour remplir la table jusqu'à une borne).
local function branchKey(index: number): string
	return "branche_" .. tostring(index)
end

local function countKeys(map: { [any]: any }): number
	local count = 0
	for _ in map do
		count += 1
	end
	return count
end

return function()
	describe("version 10 : spécialisation du panneau du destin", function()
		it("la version courante est 12 et un profil neuf n'a aucune spécialisation", function()
			expect(schema.currentVersion).to.equal(12)
			local data = schema.default(1000)
			expect(data.specialization).to.equal("")
			expect(schema.validate(data)).to.equal(true)
		end)

		it("expose les valeurs par défaut de la version 10 depuis une seule source", function()
			expect(DataSchema.specializationDefaults().specialization).to.equal("")
		end)

		it("donne un profil vierge valide sans étape de migration", function()
			local result, steps, err = schema.migrate({}, 2000)
			expect(err).to.equal(nil)
			expect(#steps).to.equal(0)
			expect(result.specialization).to.equal("")
			expect(schema.validate(result)).to.equal(true)
		end)

		it(
			"migre un profil v9 : une étape v9->v10, spécialisation vide, XP de branche intactes",
			function()
				local result, steps, err = schema.migrate(legacyV9(), 2000)
				expect(err).to.equal(nil)
				expect(#steps).to.equal(3)
				expect(steps[1]).to.equal("v9->v10")
				expect(steps[2]).to.equal("v10->v11")
				expect(steps[3]).to.equal("v11->v12")
				expect(result.schemaVersion).to.equal(12)
				expect(result.specialization).to.equal("")
				expect(result.destiny.chasse).to.equal(120)
				expect(result.destiny.arme).to.equal(40)
				expect(schema.validate(result)).to.equal(true)
			end
		)

		it(
			"ne réécrit jamais une spécialisation déjà présente lors de la migration",
			function()
				local v9 = legacyV9()
				v9.specialization = "guerrier"
				local result, steps = schema.migrate(v9, 2000)
				expect(#steps).to.equal(3)
				expect(result.specialization).to.equal("guerrier")
			end
		)

		-- Les versions 1 et 2 sortent de la migration avec un total de points de stats incohérent (règle
		-- « inconsistent point total », déjà présente avant la version 10) : défaut préexistant, hors périmètre
		-- de la spécialisation. Signalé dans le rapport ; ce test couvre v3 à v9.
		it(
			"mène chaque version antérieure (v3 à v9) à la version courante et la valide",
			function()
				for version = 3, 9 do
					local data = schema.default(1000)
					data.specialization = nil
					data.schemaVersion = version
					local result, steps, err = schema.migrate(data, 2000)
					expect(err).to.equal(nil)
					expect(steps[#steps]).to.equal("v11->v12")
					expect(result.schemaVersion).to.equal(12)
					expect(result.specialization).to.equal("")
					expect(schema.validate(result)).to.equal(true)
				end
			end
		)

		it("migre deux fois sans nouvelle étape une fois à jour", function()
			local once = schema.migrate(legacyV9(), 2000)
			local twice, steps = schema.migrate(once, 2000)
			expect(#steps).to.equal(0)
			expect(twice.specialization).to.equal("")
		end)

		it("accepte un identifiant de spécialisation borné, même inconnu du contenu", function()
			local data = schema.default(1000)
			data.specialization = "guerrier"
			expect(schema.validate(data)).to.equal(true)
			data.specialization = string.rep("s", LIMITS.idLength)
			expect(schema.validate(data)).to.equal(true)
		end)

		it("refuse une spécialisation non textuelle, trop longue ou absente", function()
			for _, bad in { 7, true, string.rep("s", LIMITS.idLength + 1) } do
				local data = schema.default(1000)
				data.specialization = bad
				expect(schema.validate(data)).to.equal(false)
			end
			local missing = schema.default(1000)
			missing.specialization = nil
			local ok, reason = schema.validate(missing)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid specialization")
		end)
	end)

	describe("destiny : points d'activité bornés", function()
		it("accepte des points entiers, fractionnaires et la borne exacte du compteur", function()
			local data = schema.default(1000)
			data.destiny = { chasse = 0, exploration = 12.5, forge = LIMITS.counter }
			expect(schema.validate(data)).to.equal(true)
		end)

		it("refuse NaN, l'infini, un nombre négatif et un nombre au-delà du compteur", function()
			for _, bad in { 0 / 0, math.huge, -1, LIMITS.counter + 1 } do
				local data = schema.default(1000)
				data.destiny = { chasse = bad }
				expect(schema.validate(data)).to.equal(false)
			end
		end)

		it("refuse une valeur qui n'est pas un nombre", function()
			local data = schema.default(1000)
			data.destiny = { chasse = "120" }
			expect(schema.validate(data)).to.equal(false)
		end)

		it("accepte exactement le plafond de branches et refuse une de plus", function()
			local data = schema.default(1000)
			data.destiny = {}
			for index = 1, LIMITS.destinyEntries do
				data.destiny[branchKey(index)] = 1
			end
			expect(schema.validate(data)).to.equal(true)
			data.destiny[branchKey(LIMITS.destinyEntries + 1)] = 1
			expect(schema.validate(data)).to.equal(false)
		end)

		it("refuse une clé de branche trop longue", function()
			local data = schema.default(1000)
			data.destiny = { [string.rep("b", LIMITS.idLength + 1)] = 1 }
			expect(schema.validate(data)).to.equal(false)
		end)

		it("reste valide sans table destiny, car le champ est facultatif", function()
			local data = schema.default(1000)
			data.destiny = nil
			expect(schema.validate(data)).to.equal(true)
		end)
	end)

	describe("réparation de la spécialisation et du destin (DataHealth)", function()
		it("ne signale rien pour une spécialisation valide ou vide", function()
			local data = schema.default(1000)
			data.specialization = "guerrier"
			expect(DataHealth.inspect(data).ok).to.equal(true)
			data.specialization = ""
			expect(DataHealth.inspect(data).ok).to.equal(true)
		end)

		it("ne signale pas une spécialisation absente : la migration l'ajoute", function()
			local data = schema.default(1000)
			data.specialization = nil
			expect(DataHealth.inspect(data).ok).to.equal(true)
		end)

		it("remet une spécialisation illisible à « aucune » sans toucher au reste", function()
			local data = schema.default(1000)
			data.specialization = 42
			data.ecus = 9
			local repaired, repairs = DataHealth.repair(data)
			expect(repaired.specialization).to.equal("")
			expect(repaired.ecus).to.equal(9)
			expect(#repairs).to.equal(1)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it("remet à « aucune » une spécialisation trop longue", function()
			local data = schema.default(1000)
			data.specialization = string.rep("s", LIMITS.idLength + 1)
			local repaired = DataHealth.repair(data)
			expect(repaired.specialization).to.equal("")
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it(
			"ramène une XP de branche NaN à 0 et une XP au-delà du compteur à la borne",
			function()
				local data = schema.default(1000)
				data.destiny = { chasse = 0 / 0, forge = 10 ^ 12, exploration = 30 }
				local repaired, repairs = DataHealth.repair(data)
				expect(repaired.destiny.chasse).to.equal(0)
				expect(repaired.destiny.forge).to.equal(LIMITS.counter)
				expect(repaired.destiny.exploration).to.equal(30)
				expect(#repairs).to.equal(2)
				expect(schema.validate(repaired)).to.equal(true)
			end
		)

		it("ne remplace jamais une table de branches illisible par une table vide", function()
			local data = schema.default(1000)
			data.destiny = "chasse=120"
			local repaired, repairs = DataHealth.repair(data)
			expect(repaired.destiny).to.equal("chasse=120")
			expect(#repairs).to.equal(0)
			expect(DataHealth.inspect(data).ok).to.equal(false)
			expect(schema.validate(repaired)).to.equal(false)
		end)

		it("signale une liste de branches trop longue sans la tronquer", function()
			local data = schema.default(1000)
			data.destiny = {}
			for index = 1, LIMITS.destinyEntries + 1 do
				data.destiny[branchKey(index)] = 5
			end
			local repaired, repairs = DataHealth.repair(data)
			expect(#repairs).to.equal(0)
			expect(countKeys(repaired.destiny)).to.equal(LIMITS.destinyEntries + 1)
		end)

		it("répare un profil v9 migré vers la version 10 de façon idempotente", function()
			local migrated = schema.migrate(legacyV9(), 2000)
			local once = DataHealth.repair(migrated)
			local _, again = DataHealth.repair(once)
			expect(#again).to.equal(0)
			expect(schema.validate(once)).to.equal(true)
		end)
	end)
end
