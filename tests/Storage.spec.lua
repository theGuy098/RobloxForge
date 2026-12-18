--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Storage = Loader.load("logic", "Storage")
local Transaction = Loader.load("logic", "Transaction")
local Seeded = Loader.load("logic", "Seeded")

local POOL = { "fer_brut", "lingot_fer", "tonneau", "fil_lin", "cristal_givre" }

local function sameLedger(a, b)
	for key, value in a do
		if b[key] ~= value then
			return false
		end
	end
	for key, value in b do
		if a[key] ~= value then
			return false
		end
	end
	return true
end

local function copy(state)
	return table.clone(state)
end

return function()
	describe("Storage (coffre personnel)", function()
		it("dépose des objets du sac dans le coffre", function()
			local state = { ["sac:fer_brut"] = 10 }
			local nextState, reason = Storage.deposit(state, "fer_brut", 4, 60)
			expect(reason).to.equal(nil)
			expect(nextState["sac:fer_brut"]).to.equal(6)
			expect(nextState["coffre:fer_brut"]).to.equal(4)
		end)

		it("ne modifie jamais l'état reçu", function()
			local state = { ["sac:fer_brut"] = 10 }
			Storage.deposit(state, "fer_brut", 4, 60)
			expect(state["sac:fer_brut"]).to.equal(10)
			expect(state["coffre:fer_brut"]).to.equal(nil)
		end)

		it("refuse de déposer plus que ce que possède le sac, sans rien changer", function()
			local state = { ["sac:fer_brut"] = 2 }
			local nextState, reason = Storage.deposit(state, "fer_brut", 3, 60)
			expect(nextState).to.equal(nil)
			expect(string.find(reason, "stock insuffisant", 1, true) ~= nil).to.equal(true)
			expect(state["sac:fer_brut"]).to.equal(2)
		end)

		it("retire du coffre vers le sac", function()
			local state = { ["coffre:tonneau"] = 5 }
			local nextState = Storage.withdraw(state, "tonneau", 5)
			expect(nextState["coffre:tonneau"]).to.equal(0)
			expect(nextState["sac:tonneau"]).to.equal(5)
		end)

		it("refuse un retrait supérieur au contenu du coffre", function()
			local nextState, reason = Storage.withdraw({ ["coffre:tonneau"] = 1 }, "tonneau", 2)
			expect(nextState).to.equal(nil)
			expect(reason ~= nil).to.equal(true)
		end)

		it("refuse un montant nul, négatif ou fractionnaire", function()
			local state = { ["sac:fer_brut"] = 10 }
			expect(Storage.deposit(state, "fer_brut", 0, 60)).to.equal(nil)
			expect(Storage.deposit(state, "fer_brut", -1, 60)).to.equal(nil)
			expect(Storage.deposit(state, "fer_brut", 1.5, 60)).to.equal(nil)
		end)

		it("refuse un identifiant d'objet vide ou contenant « : »", function()
			local state = { ["sac:fer_brut"] = 10 }
			expect(Storage.deposit(state, "", 1, 60)).to.equal(nil)
			expect(Storage.deposit(state, "fer:brut", 1, 60)).to.equal(nil)
		end)

		it("refuse un transfert entre un magasin et lui-même ou un magasin inconnu", function()
			local ops, reason = Storage.transferOps("coffre", "coffre", "fer_brut", 1)
			expect(ops).to.equal(nil)
			expect(reason).to.equal("transfert invalide")
			expect(Storage.transferOps("sac", "banque", "fer_brut", 1)).to.equal(nil)
		end)

		it("fournit des opérations compatibles avec Transaction.apply", function()
			local ops = Storage.transferOps("sac", "coffre", "fer_brut", 3)
			local ok, result = Transaction.apply({ ["sac:fer_brut"] = 3 }, ops)
			expect(ok).to.equal(true)
			expect(result["coffre:fer_brut"]).to.equal(3)
		end)

		it("empile jusqu'au plafond de pile puis ouvre un nouvel emplacement", function()
			local state = { ["coffre:fil_lin"] = 99 }
			expect(Storage.slotsUsed(state, "coffre")).to.equal(1)
			state["coffre:fil_lin"] = 100
			expect(Storage.slotsUsed(state, "coffre")).to.equal(2)
		end)

		it("respecte un plafond de pile différent quand il est fourni", function()
			expect(Storage.slotsUsed({ ["coffre:fil_lin"] = 10 }, "coffre", 4)).to.equal(3)
		end)

		it("refuse un dépôt qui dépasserait la capacité en emplacements", function()
			-- 60 emplacements occupés par 60 objets différents : un 61e objet n'a plus de place.
			local state = { ["sac:tonneau"] = 1 }
			for i = 1, 60 do
				state["coffre:objet_" .. i] = 1
			end
			local nextState, reason = Storage.deposit(state, "tonneau", 1, 60)
			expect(nextState).to.equal(nil)
			expect(string.find(reason, "coffre plein", 1, true) ~= nil).to.equal(true)
		end)

		it("accepte un dépôt qui s'ajoute à une pile existante même coffre plein", function()
			local state = { ["sac:tonneau"] = 1, ["coffre:tonneau"] = 98 }
			for i = 1, 59 do
				state["coffre:objet_" .. i] = 1
			end
			local nextState = Storage.deposit(state, "tonneau", 1, 60)
			expect(nextState ~= nil).to.equal(true)
			expect(nextState["coffre:tonneau"]).to.equal(99)
		end)

		it("refuse une capacité négative ou non entière", function()
			local state = { ["sac:fer_brut"] = 1 }
			expect(Storage.deposit(state, "fer_brut", 1, -1)).to.equal(nil)
			expect(Storage.deposit(state, "fer_brut", 1, 2.5)).to.equal(nil)
		end)

		it("trie les objets par rang puis par identifiant, sans modifier l'état", function()
			local state = { ["coffre:b"] = 1, ["coffre:a"] = 2, ["coffre:c"] = 3, ["sac:z"] = 9 }
			local rankOf = function(key)
				return if key == "c" then 0 else 1
			end
			local list = Storage.list(state, "coffre", rankOf)
			expect(list[1].key).to.equal("c")
			expect(list[2].key).to.equal("a")
			expect(list[3].key).to.equal("b")
			expect(#list).to.equal(3)
			expect(state["coffre:c"]).to.equal(3)
		end)

		it("liste par défaut en ordre alphabétique et indique les emplacements", function()
			local list = Storage.list({ ["coffre:b"] = 150, ["coffre:a"] = 1 }, "coffre")
			expect(list[1].key).to.equal("a")
			expect(list[2].slots).to.equal(2)
		end)

		it("déposer puis retirer le même montant restitue exactement l'état initial", function()
			local state = { ["sac:fer_brut"] = 12, ["coffre:fer_brut"] = 3 }
			local stored = Storage.deposit(state, "fer_brut", 7, 60)
			local back = Storage.withdraw(stored, "fer_brut", 7)
			expect(sameLedger(back, state)).to.equal(true)
		end)

		it("conserve la quantité totale d'un objet dans chaque transfert accepté", function()
			local before = { ["sac:fer_brut"] = 20, ["coffre:fer_brut"] = 5 }
			local nextState = Storage.deposit(before, "fer_brut", 8, 60)
			local ops = Storage.transferOps("sac", "coffre", "fer_brut", 8)
			expect(Transaction.conserved(before, nextState, ops)).to.equal(true)
			expect(Storage.total(nextState, "fer_brut")).to.equal(25)
		end)

		it("ne laisse jamais une quantité négative, même après une suite d'échecs", function()
			local state = { ["sac:fer_brut"] = 1 }
			for _ = 1, 20 do
				state = Storage.deposit(state, "fer_brut", 5, 60) or state
			end
			expect(state["sac:fer_brut"]).to.equal(1)
		end)

		it(
			"reste cohérent sur 300 séquences aléatoires déterministes (invariant de conservation)",
			function()
				local violations = 0
				for sequence = 1, 300 do
					local rng = Seeded.new("storage_prop:" .. sequence)
					local capacities = { 60, 120, 200 }
					local capacity = capacities[math.floor(rng() * 3) + 1]
					local state = {}
					for _, key in POOL do
						state["sac:" .. key] = math.floor(rng() * 40)
					end
					for _ = 1, 25 do
						local key = POOL[math.floor(rng() * #POOL) + 1]
						local amount = math.floor(rng() * 150) - 5
						local roll = rng()
						local before = copy(state)
						local totalsBefore = {}
						for _, pooled in POOL do
							totalsBefore[pooled] = Storage.total(before, pooled)
						end

						local nextState
						if roll < 0.45 then
							nextState = Storage.deposit(state, key, amount, capacity)
						elseif roll < 0.9 then
							nextState = Storage.withdraw(state, key, amount)
						else
							nextState =
								Storage.transfer(state, "coffre", "coffre", key, amount, capacity)
						end

						if nextState == nil then
							-- Refus : l'état ne doit rien avoir changé.
							if not sameLedger(state, before) then
								violations += 1
							end
						else
							for _, pooled in POOL do
								if Storage.total(nextState, pooled) ~= totalsBefore[pooled] then
									violations += 1
								end
							end
							if Storage.slotsUsed(nextState, "coffre") > capacity then
								violations += 1
							end
							state = nextState
						end
					end
				end
				expect(violations).to.equal(0)
			end
		)
	end)
end
