--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Books = Loader.load("logic", "Books")
local Classes = Loader.load("logic", "Classes")
local ClassData = Loader.load("data", "ClassData")
local ProgressionData = Loader.load("data", "ProgressionData")

local classes = Classes.new(ClassData, ProgressionData.stats.affinity)
local books = Books.new({
	changeCooldownSeconds = ClassData.changeCooldownSeconds,
	commonBookPrice = ClassData.commonBookPrice,
	maxBooksPerPlayer = ClassData.maxBooksPerPlayer,
}, classes)

local function newState(ecus)
	return { classId = nil, ecus = ecus or 0, books = {}, classChangedAt = 0 }
end

return function()
	describe("achat des classes communes", function()
		it("débite exactement le prix et crée un livre libre", function()
			local state = newState(1000)
			local ok = books.buy(state, "epeiste", "b1")
			expect(ok).to.equal(true)
			expect(state.ecus).to.equal(1000 - ClassData.commonBookPrice)
			expect(state.books.b1.classId).to.equal("epeiste")
			expect(state.books.b1.state).to.equal("free")
		end)

		it("refuse sans assez d'Écus, sans rien débiter ni créer", function()
			local state = newState(ClassData.commonBookPrice - 1)
			local ok, reason = books.buy(state, "epeiste", "b1")
			expect(ok).to.equal(false)
			expect(reason).to.equal("not_enough_ecus")
			expect(state.ecus).to.equal(ClassData.commonBookPrice - 1)
			expect(books.count(state)).to.equal(0)
		end)

		it("refuse les classes non communes et inconnues", function()
			local state = newState(100000)
			expect(select(2, books.buy(state, "garde_lige", "b1"))).to.equal("not_buyable")
			expect(select(2, books.buy(state, "porteur_de_vie", "b2"))).to.equal("not_buyable")
			expect(select(2, books.buy(state, "inconnue", "b3"))).to.equal("unknown_class")
			expect(state.ecus).to.equal(100000)
		end)

		it("refuse un second livre de la même classe sans débiter", function()
			local state = newState(1000)
			expect(books.buy(state, "archer", "b1")).to.equal(true)
			local ok, reason = books.buy(state, "archer", "b2")
			expect(ok).to.equal(false)
			expect(reason).to.equal("already_owned")
			expect(state.ecus).to.equal(1000 - ClassData.commonBookPrice)
		end)

		it("permet d'acheter les 30 classes communes une fois chacune", function()
			local state = newState(30 * ClassData.commonBookPrice)
			local n = 0
			for _, def in classes.listByRarity("commune") do
				n += 1
				expect(books.buy(state, def.id, "book" .. n)).to.equal(true)
			end
			expect(state.ecus).to.equal(0)
			expect(books.count(state)).to.equal(30)
		end)
	end)

	describe("attribution (quêtes, coffres)", function()
		it("refuse un identifiant de livre déjà utilisé ou invalide", function()
			local state = newState()
			expect(books.grant(state, "garde_lige", "x")).to.equal(true)
			expect(select(2, books.grant(state, "oracle_d_aube", "x"))).to.equal("invalid_book_id")
			expect(select(2, books.grant(state, "oracle_d_aube", ""))).to.equal("invalid_book_id")
			expect(select(2, books.grant(state, "garde_lige", "y"))).to.equal("already_owned")
		end)

		it("plafonne la bibliothèque", function()
			local state = newState()
			local n = 0
			for _, def in classes.list() do
				if n < ClassData.maxBooksPerPlayer then
					n += 1
					books.grant(state, def.id, "b" .. n)
				end
			end
			expect(books.count(state)).to.equal(
				ClassData.maxBooksPerPlayer > 63 and 63 or ClassData.maxBooksPerPlayer
			)
		end)
	end)

	describe("cycle livre vers classe", function()
		it("équipe un livre : la classe devient active", function()
			local state = newState(1000)
			books.buy(state, "epeiste", "b1")
			expect(books.equip(state, "b1", 1000)).to.equal(true)
			expect(state.classId).to.equal("epeiste")
			expect(state.books.b1.state).to.equal("equipped")
			expect(state.classChangedAt).to.equal(1000)
		end)

		it(
			"le premier choix de classe est libre, ensuite le délai de 10 minutes s'applique",
			function()
				local state = newState(1000)
				books.buy(state, "epeiste", "b1")
				books.buy(state, "archer", "b2")
				expect(books.equip(state, "b1", 5000)).to.equal(true)
				local ok, reason = books.equip(state, "b2", 5000 + 599)
				expect(ok).to.equal(false)
				expect(reason).to.equal("cooldown")
				expect(books.cooldownRemaining(state, 5000 + 599)).to.equal(1)
				expect(books.equip(state, "b2", 5000 + 600)).to.equal(true)
			end
		)

		it("libère l'ancien livre au changement : aucun livre détruit", function()
			local state = newState(1000)
			books.buy(state, "epeiste", "b1")
			books.buy(state, "archer", "b2")
			books.equip(state, "b1", 0)
			books.equip(state, "b2", 10000)
			expect(state.classId).to.equal("archer")
			expect(state.books.b1.state).to.equal("free")
			expect(state.books.b2.state).to.equal("equipped")
			expect(books.count(state)).to.equal(2)
		end)

		it("refuse un livre déjà équipé ou inconnu", function()
			local state = newState(1000)
			books.buy(state, "epeiste", "b1")
			books.equip(state, "b1", 0)
			expect(select(2, books.equip(state, "b1", 99999))).to.equal("already_equipped")
			expect(select(2, books.equip(state, "zzz", 99999))).to.equal("unknown_book")
		end)

		it("ne laisse jamais plus d'un livre équipé", function()
			local state = newState(100000)
			local ids = { "epeiste", "archer", "forgeron", "clerc", "mineur" }
			for i, id in ids do
				books.buy(state, id, "b" .. i)
			end
			local now = 0
			for round = 1, 50 do
				now += 700
				books.equip(state, "b" .. ((round % #ids) + 1), now)
				local equipped = 0
				for _, book in state.books do
					if book.state == "equipped" then
						equipped += 1
					end
				end
				expect(equipped).to.equal(1)
			end
		end)
	end)

	describe("retrait d'un livre (vente, échange)", function()
		it("retire un livre libre et le rend", function()
			local state = newState(1000)
			books.buy(state, "epeiste", "b1")
			local book = books.take(state, "b1")
			expect(book.classId).to.equal("epeiste")
			expect(books.count(state)).to.equal(0)
		end)

		it("refuse de retirer un livre équipé", function()
			local state = newState(1000)
			books.buy(state, "epeiste", "b1")
			books.equip(state, "b1", 0)
			local book, reason = books.take(state, "b1")
			expect(book).to.equal(nil)
			expect(reason).to.equal("book_equipped")
			expect(books.count(state)).to.equal(1)
		end)
	end)

	describe("unicité des livres sur 10 000 opérations aléatoires", function()
		it("ne duplique jamais un livre ni une classe", function()
			math.randomseed(42)
			local state = newState(1e9)
			local list = classes.list()
			local nextId = 0
			local now = 0
			for _ = 1, 10000 do
				local action = math.random(1, 4)
				local def = list[math.random(1, #list)]
				if action == 1 then
					nextId += 1
					books.buy(state, def.id, "b" .. nextId)
				elseif action == 2 then
					nextId += 1
					books.grant(state, def.id, "b" .. nextId)
				elseif action == 3 then
					now += 700
					for bookId in state.books do
						books.equip(state, bookId, now)
						break
					end
				else
					for bookId in state.books do
						books.take(state, bookId)
						break
					end
				end
				local classesSeen, equipped = {}, 0
				for _, book in state.books do
					expect(classesSeen[book.classId]).to.equal(nil)
					classesSeen[book.classId] = true
					if book.state == "equipped" then
						equipped += 1
					end
				end
				expect(equipped <= 1).to.equal(true)
			end
		end)
	end)
end
