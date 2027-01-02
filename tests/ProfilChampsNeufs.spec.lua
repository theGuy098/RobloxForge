--!nocheck
-- Les quatre champs neufs du profil (`quetesRares`, `boutiques`, `guildOutbox`, `contratsJoueurs`) : facultatifs, sans
-- changement de version. Les profils « pleins » sortent de la vraie logique de chaque service.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataSchema = Loader.load("logic", "DataSchema")
local DataHealth = Loader.load("logic", "DataHealth")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local QueteRare = Loader.load("logic", "QueteRare")
local Boutique = Loader.load("logic", "BoutiqueLouee")
local BoutiquesData = Loader.load("data", "BoutiquesData")
local Contrat = Loader.load("logic", "ContratJoueur")
local Guilde = Loader.load("logic", "GuildeJoueurs")
local GuildeData = Loader.load("data", "GuildeJoueursData")
local WEAPON = Loader.load("data", "WeaponCatalog").weapons[1]

local schema = DataSchema.new(PlayerDefaults)
local FIELDS = DataSchema.PENDING_FIELDS
-- Date réelle : bien au-delà de `LIMITS.counter`, comme os.time() en jeu.
local NOW = 1830000000
local STORE_LIMIT = 4194304

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for k, v in value do
		result[k] = copy(v)
	end
	return result
end

local function same(a, b)
	if type(a) ~= "table" or type(b) ~= "table" then
		return a == b
	end
	for k, v in a do
		if not same(v, b[k]) then
			return false
		end
	end
	for k in b do
		if a[k] == nil then
			return false
		end
	end
	return true
end

-- Comme un chargement : migration, santé, validation. Rien ne doit être réparé ni perdu. `assert` et non `expect` :
-- ces aides servent hors des `it`.
local function loadsClean(data)
	local before = copy(data)
	local migrated = schema.migrate(data, NOW)
	local repaired, repairs = DataHealth.repair(migrated, PlayerDefaults)
	local ok, reason = schema.validate(repaired)
	assert(ok, "refusé : " .. tostring(reason))
	assert(#repairs == 0, "réparé : " .. table.concat(repairs, " ; "))
	assert(DataHealth.inspect(repaired, PlayerDefaults).ok, "signalé")
	for _, name in FIELDS do
		assert(same(repaired[name], before[name]), "changé : " .. name)
	end
	-- Aller et retour JSON, comme un DataStore (Lune seulement).
	if game == nil then
		local serde = (require :: any)("@lune/serde")
		local back = serde.decode("json", serde.encode("json", before))
		local okBack, why = schema.validate(back)
		assert(okBack, "refusé après JSON : " .. tostring(why))
		for _, name in FIELDS do
			assert(same(back[name], before[name]), "changé par JSON : " .. name)
			if before[name] ~= nil then
				-- Le majorant de taille majore bien le vrai JSON.
				local real = #serde.encode("json", before[name])
				assert(DataSchema.jsonSize(before[name]) >= real, "taille sous-estimée : " .. name)
			end
		end
	end
end

local function rich()
	local data = schema.default(NOW)
	data.ecus = 10000000
	data.materials = { fer_brut = 2000, bois_cendre = 50 }
	data.consumables = { potion = 20 }
	data.items = {
		u1 = {
			defId = WEAPON.id,
			itemLevel = 10,
			rarity = "rare",
			power = 10,
			damaged = false,
			smithName = "Forgeron",
			history = { "a|b|c" },
		},
		u2 = { defId = WEAPON.id, itemLevel = 1, rarity = "commun", power = 1, damaged = false },
	}
	data.books = { b1 = { classId = PlayerDefaults.classIds[1], state = "free" } }
	return data
end

-- Boutiques : loyer, lots, achat, puis des opérations restées sans réponse.
local function shopProfile()
	local docs, down = {}, false
	local data = rich()
	local port = {
		data = function()
			return data
		end,
		now = function()
			return NOW
		end,
		flush = function()
			return true
		end,
		update = function(town, transform)
			if down then
				return false
			end
			docs[town] = transform(copy(docs[town]))
			return true
		end,
	}
	local function act(kind, fields)
		local request = copy(fields or {})
		request.kind, request.town, request.stall = kind, "val_daube", request.stall or "e4"
		local ok, reason = Boutique.execute(port, "123456789", request, 100)
		loadsClean(data)
		return ok, reason
	end
	assert(act("rent", { name = "Chez moi", vip = false }), "loyer")
	assert(
		act("stock", { itemKey = "material:fer_brut", quantity = 100, unitPrice = 5 }),
		"lot de fer"
	)
	assert(act("stock", { itemKey = "item:u1", quantity = 1, unitPrice = 500 }), "lot d'objet")
	local doc = docs.val_daube
	assert(act("unstock", { listing = doc.stalls.e4.listings[2].id }), "retrait")
	down = true
	local _, reason = act("stock", { itemKey = "item:u2", quantity = 1, unitPrice = 100000000 })
	assert(reason == "pending", "en attente")
	assert(next(data.boutiques.ops) ~= nil and data.boutiques.depot.val_daube ~= nil, "rempli")
	-- Un achat engagé mais pas encore parti : il porte la liste des classes possédées.
	assert(
		Boutique.begin(data, "123456789", {
			kind = "buy",
			town = "aureval",
			stall = "e1",
			listing = "l1",
			itemKey = "material:fer_brut",
			quantity = 2,
			unitPrice = 5,
		}, NOW),
		"achat engagé"
	)
	loadsClean(data)
	return data
end

-- Contrats : commandes, livraison reçue au dépôt, opérations restées sans réponse.
local function contractProfile()
	local data, worker, docs = rich(), rich(), {}
	local free = {
		ecus = 0,
		quantity = function()
			return 0
		end,
	}
	local function play(who, id, request)
		local op = assert(Contrat.begin(who, id, request, free, NOW))
		loadsClean(who)
		local doc, out = Contrat.apply(docs[request.town], op, NOW)
		docs[request.town] = doc
		Contrat.settle(who, op.id, out, 100)
		loadsClean(who)
		return op, out
	end
	local want = { kind = "item", id = WEAPON.category }
	local iron = { kind = "material", id = "fer_brut", minRarity = "commun", minLevel = 0 }
	local create = play(data, "111", {
		kind = "create",
		town = "aureval",
		want = iron,
		quantity = 999,
		unitPrice = 1000,
		duration = 3,
	})
	play(worker, "222", {
		kind = "fill",
		town = "aureval",
		contractId = create.id,
		want = iron,
		quantity = 10,
	})
	play(data, "111", { kind = "collect", town = "aureval" })
	-- Une livraison d'objet engagée mais pas encore partie.
	assert(Contrat.begin(data, "111", {
		kind = "fill",
		town = "aureval",
		contractId = "9:9",
		want = want,
		quantity = 1,
		itemId = "u2",
	}, free, NOW))
	assert(
		Contrat.begin(
			data,
			"111",
			{ kind = "cancel", town = "aureval", contractId = create.id, vip = true },
			free,
			NOW
		),
		"annulation"
	)
	loadsClean(data)
	assert(next(data.contratsJoueurs.ops) ~= nil, "en attente")
	return data
end

local function guildProfile()
	local data = rich()
	local limits = GuildeData
	for _, request in
		{
			{ kind = "deposit", guild = "g-abc", ecus = limits.maxEcus },
			{ kind = "deposit", guild = "g-abc", itemKey = "material:fer_brut", quantity = 999 },
			{ kind = "deposit", guild = "g-abc", itemKey = "item:u1", quantity = 1 },
			{ kind = "withdraw", guild = "g-abc", itemKey = "item:g1-5", quantity = 1 },
		}
	do
		local op, reason = Guilde.begin(data, 123456789, request, limits, NOW)
		assert(op, tostring(reason))
		loadsClean(data)
	end
	return data
end

local function rareProfile()
	local data = rich()
	data.quetesRares = QueteRare.blank()
	loadsClean(data)
	local state = data.quetesRares
	for day = 0, 20 do
		state.jours = QueteRare.noteDay(state.jours, QueteRare.day(NOW) + day)
	end
	state.semaine = QueteRare.week(NOW)
	local quest = { id = "lettre", duree = 2700, level = 1, objectifs = {} }
	assert(QueteRare.start(state, quest, NOW), "quête ouverte")
	loadsClean(data)
	QueteRare.expire(state, NOW + 5000)
	assert(QueteRare.start(state, { id = "autre", duree = 60 }, NOW), "deuxième")
	return data
end

-- Un profil qui porte les quatre champs à la fois.
local function full()
	local data = shopProfile()
	data.contratsJoueurs = contractProfile().contratsJoueurs
	data.guildOutbox = guildProfile().guildOutbox
	data.quetesRares = rareProfile().quetesRares
	-- Cinquième champ : le don à la bannière de ville, produit par sa logique.
	data.ecus += 100
	local FactionsVilles = require("../src/shared/logic/FactionsVilles")
	assert(FactionsVilles.begin(data, 4242, "aureval", "ecus", 100, NOW), "don")
	-- Sixième : une mise partie à l'hôtel des ventes.
	data.ecus += 10
	local Encheres = require("../src/shared/logic/Encheres")
	local frozen = {
		ecus = 0,
		quantity = function()
			return 0
		end,
	}
	local mise = { kind = "bid", town = "aureval", lotId = "1:1", price = 10 }
	assert(Encheres.begin(data, "4242", mise, frozen, NOW), "mise")
	return data
end

-- La plus grosse fiche qu'un objet valide puisse porter.
local function biggestItem()
	local history = {}
	for i = 1, DataSchema.LIMITS.historyLines do
		history[i] = string.rep("h", DataSchema.LIMITS.historyLineBytes)
	end
	return {
		defId = string.rep("d", DataSchema.LIMITS.defIdLength),
		rarity = string.rep("r", DataSchema.LIMITS.idLength),
		itemLevel = DataSchema.LIMITS.counter,
		power = -DataSchema.LIMITS.counter,
		damaged = false,
		durability = 100,
		upgrade = 10,
		quality = 100,
		smithName = string.rep("s", DataSchema.LIMITS.nameBytes),
		givenName = string.rep("g", DataSchema.LIMITS.nameBytes),
		history = history,
		storyItem = false,
	}
end

-- Dépôt d'étal de `n` objets énormes.
local function fillDepot(data, n)
	local depot = { ecus = 0, goods = {}, details = {} }
	data.boutiques = { seq = 0, ops = {}, towns = {}, depot = { val_daube = depot } }
	for i = 1, n do
		local key = string.format("item:00000000-0000-0000-0000-%012d", i)
		depot.goods[key] = 1
		depot.details[key] = biggestItem()
	end
end

-- Le plus gros dépôt que la logique laisse grossir : le plafond, plus les lots de tous les étals rendus d'un coup.
local function worstDepot()
	local towns = 0
	for _ in BoutiquesData.villes do
		towns += 1
	end
	return BoutiquesData.maxDepot + towns * BoutiquesData.slots
end

return function()
	describe("absents", function()
		it("un profil neuf n'a aucun des quatre champs, et la version ne bouge pas", function()
			local data = schema.default(NOW)
			expect(schema.currentVersion).to.equal(12)
			for _, name in FIELDS do
				expect(data[name]).to.equal(nil)
			end
			loadsClean(data)
		end)

		it("un ancien profil se charge sans les recevoir", function()
			local old = rich()
			old.schemaVersion = 11
			old.arbre = nil
			local migrated = schema.migrate(old, NOW)
			local repaired, repairs = DataHealth.repair(migrated, PlayerDefaults)
			expect(schema.validate(repaired)).to.equal(true)
			expect(#repairs).to.equal(0)
			for _, name in FIELDS do
				expect(repaired[name]).to.equal(nil)
			end
		end)
	end)

	describe("profils produits par les services", function()
		it("les quatre champs ensemble sont acceptés, sans rien changer", function()
			local data = full()
			for _, name in FIELDS do
				expect(data[name]).to.be.ok()
			end
			loadsClean(data)
		end)

		it("la taille réelle reste petite", function()
			local data = full()
			local total = 0
			for _, name in FIELDS do
				total += DataSchema.jsonSize(data[name])
			end
			expect(total < 20000).to.equal(true)
		end)

		if game == nil then
			it("le service crée la mémoire des quêtes rares, une seule fois", function()
				local Faux = (require :: any)("./support/FauxServeur")
				local quiet = {
					get = function()
						return false, nil
					end,
					update = function()
						return false, nil
					end,
				}
				local m = Faux.monde({ doubles = { QuestService = {}, ClassService = {} } })
				local service = m.service("QueteRareService")
				local data = Faux.profil(3)
				local player = m.joueur(5, data)
				service.start({
					getData = function(p)
						return m.profils[p]
					end,
					store = quiet,
				})
				expect(data.quetesRares).to.equal(nil)
				m.appelle(player, "QueteRareState")
				expect(same(data.quetesRares, QueteRare.blank())).to.equal(true)
				data.quetesRares.faites.lettre = { jour = 1, issue = "reussie" }
				m.appelle(player, "QueteRareState")
				expect(data.quetesRares.faites.lettre.issue).to.equal("reussie")
			end)
		end
	end)

	describe("abîmé", function()
		it("ne remet jamais à blanc un champ qui porte des biens : gardé et signalé", function()
			local damages = {
				{
					"boutiques",
					function(d)
						d.boutiques.depot.val_daube.ecus = -5
					end,
				},
				{
					"boutiques",
					function(d)
						d.boutiques.ops = "abîmé"
					end,
				},
				{
					"guildOutbox",
					function(d)
						local _, op = next(d.guildOutbox.ops)
						op.seq = 1.5
					end,
				},
				{
					"guildOutbox",
					function(d)
						d.guildOutbox = "abîmé"
					end,
				},
				{
					"contratsJoueurs",
					function(d)
						d.contratsJoueurs.ops = nil
					end,
				},
				{
					"contratsJoueurs",
					function(d)
						d.contratsJoueurs.depot.aureval = 7
					end,
				},
			}
			for _, damage in damages do
				local name, break_ = damage[1], damage[2]
				local data = full()
				break_(data)
				local before = copy(data[name])
				local repaired = DataHealth.repair(data, PlayerDefaults)
				expect(same(repaired[name], before)).to.equal(true)
				local report = DataHealth.inspect(data, PlayerDefaults)
				expect(report.ok).to.equal(false)
				expect(string.find(report.problems[1], name, 1, true)).to.be.ok()
				local ok, reason = schema.validate(repaired)
				expect(ok).to.equal(false)
				expect(reason).to.equal("invalid " .. name)
			end
		end)

		it("répare les quêtes rares sans jamais rouvrir une quête", function()
			local data = rareProfile()
			local state = data.quetesRares
			state.jours = { 1, "x", 2.5, 3 }
			state.semaine = -1
			state.faites.lettre = "abîmé"
			state.active.index = 0
			local repaired = DataHealth.repair(data, PlayerDefaults)
			local ok, reason = schema.validate(repaired)
			expect(reason).to.equal(nil)
			expect(ok).to.equal(true)
			expect(#repaired.quetesRares.jours).to.equal(2)
			expect(repaired.quetesRares.faites.lettre.issue).to.equal("expiree")
			expect(repaired.quetesRares.faites.autre).to.be.ok()
			expect(repaired.quetesRares.active).to.equal(nil)
			-- Un champ qui n'est pas une table est gardé : jamais une mémoire neuve à sa place.
			data.quetesRares = "abîmé"
			expect(DataHealth.repair(data, PlayerDefaults).quetesRares).to.equal("abîmé")
			expect(schema.validate(data)).to.equal(false)
		end)
	end)

	describe("énorme", function()
		it("borne les opérations, les villes et la profondeur", function()
			local data = shopProfile()
			local _, op = next(data.boutiques.ops)
			for i = 1, DataSchema.LIMITS.pendingOps + 1 do
				data.boutiques.ops["9:" .. i] = copy(op)
			end
			expect(schema.validate(data)).to.equal(false)
			data = shopProfile()
			for i = 1, DataSchema.LIMITS.pendingTowns + 1 do
				data.boutiques.towns["v" .. i] = true
			end
			expect(schema.validate(data)).to.equal(false)
			data = shopProfile()
			local loop = {}
			loop.self = loop
			data.boutiques.depot.val_daube.details["item:x"] = loop
			expect(schema.validate(data)).to.equal(false)
		end)

		it("au-delà du seuil de taille : signalé, gardé, jamais refusé", function()
			local data = rich()
			fillDepot(data, 2000)
			expect(DataSchema.jsonSize(data.boutiques) > DataSchema.LIMITS.pendingBytes).to.equal(
				true
			)
			local ok, reason = schema.validate(data)
			expect(reason).to.equal(nil)
			expect(ok).to.equal(true)
			local repaired = DataHealth.repair(data, PlayerDefaults)
			expect(same(repaired.boutiques, data.boutiques)).to.equal(true)
			expect(DataHealth.inspect(data, PlayerDefaults).ok).to.equal(false)
		end)

		it("pire dépôt d'étal et sac plein d'objets énormes : sous les 4 Mo", function()
			local data = rich()
			fillDepot(data, worstDepot())
			for i = 1, DataSchema.MAX_ITEMS - 2 do
				data.items[string.format("00000000-0000-0000-0000-%012d", i + 500000)] =
					biggestItem()
			end
			local ok, reason = schema.validate(data)
			expect(reason).to.equal(nil)
			expect(ok).to.equal(true)
			if game == nil then
				local serde = (require :: any)("@lune/serde")
				local bytes = #serde.encode("json", data)
				print(string.format("pire profil : %d octets sur %d", bytes, STORE_LIMIT))
				expect(bytes < STORE_LIMIT).to.equal(true)
			end
		end)
	end)

	it("les villes et opérations réelles tiennent dans les bornes", function()
		local towns = 0
		for _ in BoutiquesData.villes do
			towns += 1
		end
		local L = DataSchema.LIMITS
		expect(towns <= L.pendingTowns).to.equal(true)
		expect(BoutiquesData.maxPending <= L.pendingOps).to.equal(true)
		expect(Contrat.rules.maxPending <= L.pendingOps).to.equal(true)
		expect(GuildeData.maxPending <= L.pendingOps).to.equal(true)
	end)
end
