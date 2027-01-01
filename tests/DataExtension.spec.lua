--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local Receipt = Loader.load("logic", "Receipt")

local schema = DataSchema.new(PlayerDefaults)
local LIMITS = DataSchema.LIMITS

-- Champs ajoutés par la version 7 : un profil antérieur ne les possède pas.
local EXTENSION_KEYS = {
	"dailyReward",
	"tutorial",
	"mainQuest",
	"questJournal",
	"achievements",
	"reputation",
	"loreJournal",
	"monetisation",
	"season",
	"settings",
	"lootPity",
	"mastery",
	"cinematicSeen",
	"patchNotesSeen",
}

-- Profil écrit par la version `version` : on retire ce qu'elle ne connaissait pas encore. Les profils
-- anciens ont des stats à zéro avant la version 3 (points de départ offerts ensuite).
local function legacyAt(version)
	local data = DataSchema.new(PlayerDefaults).default(1000)
	for _, key in EXTENSION_KEYS do
		data[key] = nil
	end
	data.schemaVersion = version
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
	if version < 4 then
		data.introSeen = nil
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

-- Taille JSON approximée (clés et valeurs). Suffit à borner un profil sans dépendre de serde.
local function encodedSize(value)
	local kind = type(value)
	if kind == "string" then
		return #value + 2
	elseif kind == "number" then
		return #tostring(value)
	elseif kind == "boolean" then
		return if value then 4 else 5
	elseif kind == "table" then
		local size = 2
		for key, item in value do
			size += #tostring(key) + 4 + encodedSize(item)
		end
		return size
	end
	return 4
end

-- Profil sain dont chaque champ de la version 7 est au maximum autorisé.
local function fullProfile()
	local data = schema.default(1000)
	for i = 1, LIMITS.achievements do
		data.achievements[i] = LIMITS.counter
	end
	for i = 1, 32 do
		data.reputation["ville_" .. i] = { points = 3000, day = 20000, gained = 100, lost = 100 }
		data.lootPity["rarete_" .. i] = 5
		data.mastery["metier_" .. i] = { level = 100, xp = 1000 }
		data.season.dayXp["branche_" .. i] = 10
	end
	local ids = {}
	for i = 1, LIMITS.receiptIds do
		ids[i] = "achat_" .. string.rep("x", 40) .. i
	end
	data.monetisation = "p=" .. table.concat(ids, ",") .. "|"
	for i = 1, LIMITS.doneEntries do
		data.tutorial.done["etape_" .. i] = true
		data.mainQuest.done["quete_" .. i] = true
	end
	for i = 1, LIMITS.seasonTiers do
		data.season.claimedFree[tostring(i)] = true
		data.season.claimedPremium[tostring(i)] = true
	end
	data.loreJournal = string.rep("A", LIMITS.loreText)
	data.cinematicSeen = string.rep("c", LIMITS.cinematicText)
	data.patchNotesSeen = string.rep("9", LIMITS.patchText)
	return data
end

return function()
	describe("valeurs par défaut de la version 7", function()
		it("ajoute chaque champ v7 avec une valeur sûre pour un joueur neuf", function()
			local data = schema.default(1000)
			expect(data.dailyReward.lastClaimDay).to.equal(-1)
			expect(data.dailyReward.streak).to.equal(0)
			expect(data.tutorial.index).to.equal(0)
			expect(data.tutorial.skipped).to.equal(false)
			expect(data.mainQuest.current).to.equal(nil)
			expect(data.questJournal.tracked).to.equal(nil)
			expect(next(data.achievements)).to.equal(nil)
			expect(next(data.reputation)).to.equal(nil)
			expect(data.loreJournal).to.equal("")
			expect(data.monetisation).to.equal("")
			expect(data.season.seasonId).to.equal("")
			expect(next(data.season.claimedFree)).to.equal(nil)
			expect(data.settings.accessibility.colorblind).to.equal("none")
			expect(data.settings.quality).to.equal("auto")
			expect(data.cinematicSeen).to.equal("")
			expect(data.patchNotesSeen).to.equal("")
		end)

		it("produit un profil par défaut qui se valide et reste sous 8 Ko", function()
			local data = schema.default(1000)
			expect(schema.validate(data)).to.equal(true)
			expect(encodedSize(data) < 8192).to.equal(true)
		end)

		it("donne des tables neuves à chaque profil, sans partage entre joueurs", function()
			local first = schema.default(1)
			local second = schema.default(2)
			first.achievements[1] = 7
			first.settings.audioMix.musique = 0.1
			expect(second.achievements[1]).to.equal(nil)
			expect(second.settings.audioMix.musique).to.equal(nil)
			local a = DataSchema.extensionDefaults()
			a.tutorial.done.x = true
			expect(DataSchema.extensionDefaults().tutorial.done.x).to.equal(nil)
		end)

		it("donne à la monétisation vide un état de joueur neuf lisible par Receipt", function()
			local state = Receipt.deserialize(schema.default(1000).monetisation)
			expect(state).to.be.ok()
			expect(#state.purchases).to.equal(0)
		end)

		it("expose les bornes de la version 7", function()
			expect(LIMITS.achievements).to.equal(500)
			expect(LIMITS.receiptIds).to.equal(200)
			expect(LIMITS.monetisationText).to.equal(16384)
		end)
	end)

	describe("migration vers la version 7", function()
		it("ajoute tous les champs v7 à un profil v6, avec leurs valeurs par défaut", function()
			local result, steps, err = schema.migrate(legacyAt(6), 2000)
			expect(err).to.equal(nil)
			expect(#steps).to.equal(6)
			expect(steps[1]).to.equal("v6->v7")
			expect(steps[2]).to.equal("v7->v8")
			expect(steps[3]).to.equal("v8->v9")
			expect(steps[4]).to.equal("v9->v10")
			expect(steps[5]).to.equal("v10->v11")
			expect(steps[6]).to.equal("v11->v12")
			for _, key in EXTENSION_KEYS do
				expect(result[key] ~= nil).to.equal(true)
			end
			expect(result.schemaVersion).to.equal(12)
			expect(schema.validate(result)).to.equal(true)
		end)

		it("mène chaque version antérieure (v1 à v6) à la version 7 et la valide", function()
			for version = 1, 6 do
				local result, steps, err = schema.migrate(legacyAt(version), 2000)
				expect(err).to.equal(nil)
				expect(#steps).to.equal(12 - version)
				expect(steps[#steps]).to.equal("v11->v12")
				expect(result.schemaVersion).to.equal(12)
				expect(schema.validate(result)).to.equal(true)
			end
		end)

		it("conserve les valeurs existantes d'un profil v6", function()
			local v6 = legacyAt(6)
			v6.ecus = 42
			v6.level = 4
			v6.unspentPoints = 12
			v6.items = {
				a1 = {
					defId = "epee_001",
					itemLevel = 2,
					rarity = "rare",
					power = 5,
					damaged = false,
				},
			}
			local result = schema.migrate(v6, 2000)
			expect(result.ecus).to.equal(42)
			expect(result.level).to.equal(4)
			expect(result.items.a1.defId).to.equal("epee_001")
			expect(result.items.a1.power).to.equal(5)
		end)

		it("ne réécrit jamais un champ v7 déjà rempli", function()
			local data = schema.default(1000)
			data.tutorial.index = 5
			data.tutorial.done.intro = true
			data.dailyReward = { lastClaimDay = 20000, streak = 3 }
			local result, steps = schema.migrate(data, 2000)
			expect(#steps).to.equal(0)
			expect(result.tutorial.index).to.equal(5)
			expect(result.tutorial.done.intro).to.equal(true)
			expect(result.dailyReward.streak).to.equal(3)
		end)

		it("est idempotente : migrer un profil déjà à jour ne change rien", function()
			local once = schema.migrate(legacyAt(6), 2000)
			local twice, steps = schema.migrate(once, 2000)
			expect(#steps).to.equal(0)
			expect(twice.season.seasonId).to.equal(once.season.seasonId)
			expect(twice.settings.quality).to.equal(once.settings.quality)
			expect(schema.validate(twice)).to.equal(true)
		end)

		it("refuse un profil v7 auquel il manque un champ v7", function()
			local data = schema.default(1000)
			data.dailyReward = nil
			local ok, reason = schema.validate(data)
			expect(ok).to.equal(false)
			expect(reason).to.equal("invalid dailyReward")
		end)
	end)

	describe("validation des champs de la version 7", function()
		it("accepte les bornes exactes de la récompense quotidienne", function()
			local data = schema.default(1000)
			data.dailyReward = { lastClaimDay = -1, streak = 0 }
			expect(schema.validate(data)).to.equal(true)
			data.dailyReward = { lastClaimDay = -2, streak = 0 }
			expect(schema.validate(data)).to.equal(false)
			data.dailyReward = { lastClaimDay = 20000, streak = 1.5 }
			expect(schema.validate(data)).to.equal(false)
		end)

		it("refuse un tutoriel dont l'index est négatif, NaN ou non booléen", function()
			local data = schema.default(1000)
			data.tutorial.index = -1
			expect(schema.validate(data)).to.equal(false)
			data.tutorial.index = 0 / 0
			expect(schema.validate(data)).to.equal(false)
			data.tutorial.index = 0
			data.tutorial.skipped = "oui"
			expect(schema.validate(data)).to.equal(false)
			data.tutorial.skipped = false
			data.tutorial.done.intro = 1
			expect(schema.validate(data)).to.equal(false)
		end)

		it(
			"refuse une quête principale aux identifiants trop longs ou à l'objectif hors bornes",
			function()
				local data = schema.default(1000)
				data.mainQuest.current = string.rep("q", LIMITS.idLength + 1)
				expect(schema.validate(data)).to.equal(false)
				data.mainQuest.current = nil
				expect(schema.validate(data)).to.equal(true)
				data.mainQuest.count = LIMITS.step + 1
				expect(schema.validate(data)).to.equal(false)
			end
		)

		it("refuse un suivi de quête qui n'est pas un identifiant", function()
			local data = schema.default(1000)
			data.questJournal.tracked = 12
			expect(schema.validate(data)).to.equal(false)
		end)

		it("refuse une liste de succès trouée, non entière ou trop longue", function()
			local data = schema.default(1000)
			data.achievements = { 1, nil, 3 }
			expect(schema.validate(data)).to.equal(false)
			data.achievements = { 1.5 }
			expect(schema.validate(data)).to.equal(false)
			data.achievements = {}
			for i = 1, LIMITS.achievements + 1 do
				data.achievements[i] = 0
			end
			expect(schema.validate(data)).to.equal(false)
			data.achievements[LIMITS.achievements + 1] = nil
			expect(schema.validate(data)).to.equal(true)
		end)

		it("refuse une réputation trop étendue ou à points négatifs", function()
			local data = schema.default(1000)
			for i = 1, LIMITS.groupEntries + 1 do
				data.reputation["ville_" .. i] = { points = 0, day = 1, gained = 0, lost = 0 }
			end
			expect(schema.validate(data)).to.equal(false)
			data.reputation = { ville = { points = -4, day = 1, gained = 0, lost = 0 } }
			expect(schema.validate(data)).to.equal(false)
			data.reputation = { ville = { points = 4, day = 1, gained = 0, lost = 0 } }
			expect(schema.validate(data)).to.equal(true)
		end)

		it("borne le journal de lore à 1024 caractères", function()
			local data = schema.default(1000)
			data.loreJournal = string.rep("A", LIMITS.loreText + 1)
			expect(schema.validate(data)).to.equal(false)
			data.loreJournal = string.rep("A", LIMITS.loreText)
			expect(schema.validate(data)).to.equal(true)
		end)

		it("valide la forme des achats et borne la mémoire des reçus à 200", function()
			local data = schema.default(1000)
			data.monetisation = "x"
			expect(schema.validate(data)).to.equal(false)
			data.monetisation = "p=achat_a,achat_b|"
			expect(schema.validate(data)).to.equal(true)
			local ids = {}
			for i = 1, LIMITS.receiptIds + 1 do
				ids[i] = "a" .. i
			end
			data.monetisation = "p=" .. table.concat(ids, ",") .. "|"
			expect(schema.validate(data)).to.equal(false)
		end)

		it("refuse une monétisation trop longue", function()
			local data = schema.default(1000)
			data.monetisation = "p=|" .. string.rep("x", LIMITS.monetisationText)
			expect(schema.validate(data)).to.equal(false)
		end)

		it(
			"refuse une passe de saison aux paliers non booléens ou à l'identifiant trop long",
			function()
				local data = schema.default(1000)
				data.season.claimedFree = { ["1"] = 1 }
				expect(schema.validate(data)).to.equal(false)
				data.season.claimedFree = { ["1"] = true }
				data.season.seasonId = string.rep("s", LIMITS.idLength + 1)
				expect(schema.validate(data)).to.equal(false)
				data.season.seasonId = "saison_1"
				expect(schema.validate(data)).to.equal(true)
			end
		)

		it("refuse des réglages hors de leurs formes", function()
			local data = schema.default(1000)
			data.settings.accessibility.colorblind = 3
			expect(schema.validate(data)).to.equal(false)
			data.settings.accessibility.colorblind = "none"
			data.settings.accessibility.textScale = 3
			expect(schema.validate(data)).to.equal(false)
			data.settings.accessibility.textScale = 1
			data.settings.audioMix = { musique = 1.5 }
			expect(schema.validate(data)).to.equal(false)
			data.settings.audioMix = { musique = 0.5 }
			data.settings.quality = ""
			expect(schema.validate(data)).to.equal(false)
		end)

		it("refuse plus de 32 compteurs de pitié", function()
			local data = schema.default(1000)
			for i = 1, LIMITS.groupEntries + 1 do
				data.lootPity["rarete_" .. i] = 0
			end
			expect(schema.validate(data)).to.equal(false)
		end)

		it("borne le niveau de maîtrise entre 1 et 100", function()
			local data = schema.default(1000)
			data.mastery = { forge = { level = 0, xp = 0 } }
			expect(schema.validate(data)).to.equal(false)
			data.mastery = { forge = { level = 101, xp = 0 } }
			expect(schema.validate(data)).to.equal(false)
			data.mastery = { forge = { level = 100, xp = 0 } }
			expect(schema.validate(data)).to.equal(true)
		end)

		it("refuse des cinématiques ou une version de patch trop longues", function()
			local data = schema.default(1000)
			data.cinematicSeen = string.rep("c", LIMITS.cinematicText + 1)
			expect(schema.validate(data)).to.equal(false)
			data.cinematicSeen = ""
			data.patchNotesSeen = string.rep("9", LIMITS.patchText + 1)
			expect(schema.validate(data)).to.equal(false)
		end)
	end)

	describe("taille du profil", function()
		it("reste sous la limite de profil même avec tous les champs v7 au plafond", function()
			local data = fullProfile()
			expect(schema.validate(data)).to.equal(true)
			expect(encodedSize(data) < 64 * 1024).to.equal(true)
		end)

		it("garde le profil par défaut sous 8 Ko après migration depuis v1", function()
			local result = schema.migrate(legacyAt(1), 2000)
			expect(encodedSize(result) < 8192).to.equal(true)
		end)
	end)

	describe("réparation des champs v7", function()
		it("tronque une réputation trop étendue sans créer de points", function()
			local data = schema.default(1000)
			for i = 1, LIMITS.groupEntries + 4 do
				data.reputation[string.format("ville_%02d", i)] = {
					points = 10,
					day = 1,
					gained = 0,
					lost = 0,
				}
			end
			local repaired, repairs = DataHealth.repair(data)
			local count = 0
			for _ in repaired.reputation do
				count += 1
			end
			expect(count).to.equal(LIMITS.groupEntries)
			expect(#repairs > 0).to.equal(true)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it("ramène les réglages invalides à leurs valeurs par défaut", function()
			local data = schema.default(1000)
			data.settings.accessibility.textScale = 0 / 0
			data.settings.accessibility.colorblind = 5
			data.settings.quality = 12
			data.settings.audioMix = { musique = 1.7, sons = math.huge }
			local repaired = DataHealth.repair(data)
			expect(repaired.settings.accessibility.textScale).to.equal(1)
			expect(repaired.settings.accessibility.colorblind).to.equal("none")
			expect(repaired.settings.quality).to.equal("auto")
			expect(repaired.settings.audioMix.musique).to.equal(1)
			expect(repaired.settings.audioMix.sons).to.equal(nil)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it(
			"ne remet jamais à zéro la monétisation : elle reste telle quelle et refuse le profil",
			function()
				local data = schema.default(1000)
				data.monetisation = "p=achat_1|" .. string.rep("x", LIMITS.monetisationText)
				local repaired, repairs = DataHealth.repair(data)
				expect(repaired.monetisation).to.equal(data.monetisation)
				expect(#repairs).to.equal(0)
				expect(schema.validate(repaired)).to.equal(false)
			end
		)

		it(
			"ne remet jamais à zéro une récompense réclamée : date illisible laissée et signalée",
			function()
				local data = schema.default(1000)
				data.dailyReward.lastClaimDay = 0 / 0
				local repaired = DataHealth.repair(data)
				expect(repaired.dailyReward.lastClaimDay ~= repaired.dailyReward.lastClaimDay).to.equal(
					true
				)
				expect(DataHealth.inspect(data).ok).to.equal(false)
				expect(schema.validate(repaired)).to.equal(false)
			end
		)

		it("ne réinitialise pas un tutoriel ou une quête principale de type invalide", function()
			local data = schema.default(1000)
			data.tutorial = "fini"
			data.mainQuest = 3
			local repaired, repairs = DataHealth.repair(data)
			expect(repaired.tutorial).to.equal("fini")
			expect(repaired.mainQuest).to.equal(3)
			expect(#repairs).to.equal(0)
			expect(schema.validate(repaired)).to.equal(false)
		end)

		it("considère accompli un palier de saison dont l'indicateur est illisible", function()
			local data = schema.default(1000)
			data.season.claimedFree = { ["1"] = "oui", ["2"] = true }
			local repaired = DataHealth.repair(data)
			expect(repaired.season.claimedFree["1"]).to.equal(true)
			expect(repaired.season.claimedFree["2"]).to.equal(true)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it("refuse de réparer une carte d'acquis dont une clé n'est pas textuelle", function()
			local data = schema.default(1000)
			data.season.claimedPremium = { [1] = true }
			local repaired, repairs = DataHealth.repair(data)
			expect(repaired.season.claimedPremium[1]).to.equal(true)
			expect(#repairs).to.equal(0)
			expect(schema.validate(repaired)).to.equal(false)
		end)

		it("vide un texte de lore trop long, sans toucher au reste du profil", function()
			local data = schema.default(1000)
			data.ecus = 9
			data.loreJournal = string.rep("A", LIMITS.loreText + 1)
			local repaired = DataHealth.repair(data)
			expect(repaired.loreJournal).to.equal("")
			expect(repaired.ecus).to.equal(9)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it("retire un suivi de quête illisible et garde la table", function()
			local data = schema.default(1000)
			data.questJournal.tracked = 12
			local repaired = DataHealth.repair(data)
			expect(repaired.questJournal.tracked).to.equal(nil)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it("plafonne les compteurs de pitié et ne crée pas de compteur", function()
			local data = schema.default(1000)
			data.lootPity = { rare = 1e12, epique = -5 }
			local repaired = DataHealth.repair(data)
			expect(repaired.lootPity.rare).to.equal(LIMITS.counter)
			expect(repaired.lootPity.epique).to.equal(0)
			expect(schema.validate(repaired)).to.equal(true)
		end)

		it(
			"laisse un succès négatif tel quel : il n'est pas réparé et refuse le profil",
			function()
				local data = schema.default(1000)
				data.achievements = { 4, 2 }
				data.achievements[2] = -1
				local repaired, repairs = DataHealth.repair(data)
				expect(repaired.achievements[2]).to.equal(-1)
				expect(#repairs).to.equal(0)
				expect(schema.validate(repaired)).to.equal(false)
			end
		)

		it("répare un profil v7 corrompu de façon idempotente", function()
			local data = schema.default(1000)
			data.settings.audioMix = { musique = 2.5 }
			data.season.xp = -9
			data.reputation = { ville = { points = 5, day = 1, gained = -1, lost = 0 } }
			local once = DataHealth.repair(data)
			local twice, repairsAgain = DataHealth.repair(once)
			expect(#repairsAgain).to.equal(0)
			expect(twice.season.xp).to.equal(0)
			expect(twice.reputation.ville.gained).to.equal(0)
			expect(schema.validate(twice)).to.equal(true)
		end)
	end)
end
