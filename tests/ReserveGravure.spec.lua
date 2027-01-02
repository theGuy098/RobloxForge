--!nocheck
-- Gravure et Réserve interdite : la logique, le champ de profil, puis le vrai ReserveGravureService sous Lune.
return function()
	if game ~= nil then
		return
	end
	local Faux = (require :: any)("./support/FauxServeur")
	local ServerConfig = require("../src/shared/data/ServerConfig")
	local Data = require("../src/shared/data/ReserveGravureData")
	local ClassData = require("../src/shared/data/ClassData")
	local Logic = require("../src/shared/logic/ReserveGravure")
	local ItemHistory = require("../src/shared/logic/ItemHistory")
	local DataSchema = require("../src/shared/logic/DataSchema")
	local DataHealth = require("../src/shared/logic/DataHealth")
	local PlayerDefaults = require("../src/shared/data/PlayerDefaults")
	local Validators = require("../src/shared/logic/Validators")
	local definitions = require("../src/shared/data/remotes/ReserveGravure")(Validators)
	local Textes = require("../src/shared/data/textes/ReserveGravure")

	local function essai(run)
		local features = ServerConfig.features :: any
		local before = features.reserveGravure
		features.reserveGravure = true
		local ok, err = pcall(function()
			local m = Faux.monde({
				doubles = { ClassService = { pushInitial = function() end } },
			})
			local near = { value = true }
			m.service("ReserveGravureService").start({
				near = function()
					return near.value
				end,
			})
			local profile = Faux.profil(1)
			profile.items = { a = { defId = "epees_001", history = {} } }
			local player = m.joueur(1, profile, 0, 0, 0)
			run(m, player, profile, near)
		end)
		features.reserveGravure = before
		assert(ok, tostring(err))
	end

	local function finir(profile, quest)
		profile.mainQuest = profile.mainQuest or { index = 1, count = 0, done = {} }
		profile.mainQuest.done[quest] = true
	end

	describe("ReserveGravure", function()
		it("textes dans les deux langues, livres rares existants, trois remotes", function()
			for key in Textes.fr do
				expect(Textes.en[key]).to.be.ok()
			end
			for _, id in Data.formulas do
				expect(Textes.fr["gravure_" .. id]).to.be.ok()
			end
			local rarity = {}
			for _, def in ClassData.classes do
				rarity[def.id] = def.rarity
			end
			for _, book in Data.books do
				expect(rarity[book.classId]).to.equal("rare")
				expect(book.deed.target > 0).to.equal(true)
			end
			expect(#definitions).to.equal(3)
		end)

		it("l'acte des lieux découverts est atteignable", function()
			local WorldPlaces = require("../src/shared/logic/WorldPlaces")
			for _, book in Data.books do
				if book.deed.kind == "lieux" then
					expect(book.deed.target <= #WorldPlaces.cities(true)).to.equal(true)
				end
			end
		end)

		it("une arme porte une seule gravure, écrite dans son histoire", function()
			local item = { history = {} }
			expect(Logic.engraveItem(item, "texte libre", 10)).to.equal("formule")
			expect(Logic.engraveItem(item, "nom_garde", 10)).to.equal(nil)
			expect(Logic.engraveItem(item, "nom_garde", 10)).to.equal("deja_grave")
			expect(Logic.engraveItem(item, "souvenir_feu", 11)).to.equal(nil)
			expect(#item.history).to.equal(1)
			expect(Logic.itemFormula(item)).to.equal("souvenir_feu")
			expect(ItemHistory.decode(item.history[1]).code).to.equal("grave")
		end)

		it(
			"champ facultatif : valide, refusé s'il est illisible, réparé sans rien perdre de lisible",
			function()
				local schema = DataSchema.new(PlayerDefaults)
				local data = schema.default(1800000000)
				expect(data.reserveGravure).to.equal(nil)
				data.reserveGravure =
					{ obtenus = { sceau_brise = true }, livres = { b1 = "nom_garde" } }
				expect(schema.validate(data)).to.equal(true)
				data.reserveGravure.livres.b2 = 7
				local ok, why = schema.validate(data)
				expect(ok).to.equal(false)
				expect(why).to.equal("invalid reserveGravure")
				local repaired = DataHealth.repair(data, PlayerDefaults)
				expect(schema.validate(repaired)).to.equal(true)
				expect(repaired.reserveGravure.obtenus.sceau_brise).to.equal(true)
				expect(repaired.reserveGravure.livres.b1).to.equal("nom_garde")
				expect(repaired.reserveGravure.livres.b2).to.equal(nil)
			end
		)

		it("la Réserve se mérite : histoire, acte, bibliothécaire, une seule fois", function()
			essai(function(m, player, profile, near)
				local function prendre()
					return m.appelle(player, "ReserveGravureLivre", "garde_des_archives")
				end
				expect(prendre().reason).to.equal("fermee")
				finir(profile, "c5_04")
				expect(prendre().reason).to.equal("acte")
				profile.quests = { active = {}, done = {} }
				for i = 1, 15 do
					profile.quests.done["q" .. i] = true
				end
				near.value = false
				expect(prendre().reason).to.equal("loin")
				near.value = true
				local ecus = profile.ecus
				expect(prendre().ok).to.equal(true)
				expect(profile.ecus).to.equal(ecus)
				local bookId = next(profile.books)
				expect(profile.books[bookId].classId).to.equal("garde_des_archives")
				profile.books[bookId] = nil
				expect(prendre().reason).to.equal("deja_pris")
				expect(m.appelle(player, "ReserveGravureLivre", "epeiste").reason).to.equal(
					"inconnu"
				)
			end)
		end)

		it("graver : après la leçon seulement, son arme et son livre", function()
			essai(function(m, player, profile)
				local function graver(kind, id, formula)
					return m.appelle(player, "ReserveGravureGraver", kind, id, formula)
				end
				expect(graver("arme", "a", "nom_garde").reason).to.equal("fermee")
				finir(profile, "c5_03")
				expect(graver("arme", "z", "nom_garde").reason).to.equal("inconnu")
				expect(graver("arme", "a", "n'importe quoi").reason).to.equal("formule")
				expect(graver("arme", "a", "nom_garde").ok).to.equal(true)
				expect(Logic.itemFormula(profile.items.a)).to.equal("nom_garde")
				profile.books = { b1 = { classId = "epeiste", state = "free" } }
				expect(graver("livre", "b9", "nom_garde").reason).to.equal("inconnu")
				local answer = graver("livre", "b1", "lieu_route")
				expect(answer.ok).to.equal(true)
				expect(answer.vue.books[1].formula).to.equal("lieu_route")
			end)
		end)

		it("drapeau éteint : aucune remote branchée", function()
			local features = ServerConfig.features :: any
			local before = features.reserveGravure
			features.reserveGravure = false
			local m = Faux.monde({})
			m.service("ReserveGravureService").start()
			features.reserveGravure = before
			local ok = pcall(function()
				local player = m.joueur(1, Faux.profil(1), 0, 0, 0)
				assert(m.appelle(player, "ReserveGravureEtat") ~= nil)
			end)
			expect(ok).to.equal(false)
		end)
	end)
end
