--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Transaction = Loader.load("logic", "Transaction")

local function state(values)
	return table.clone(values)
end

return function()
	describe("apply", function()
		it("ajoute puis retire une quantité", function()
			local ok, result = Transaction.apply({ fer = 2 }, {
				{ kind = "add", key = "fer", amount = 3 },
				{ kind = "remove", key = "fer", amount = 4 },
			})
			expect(ok).to.equal(true)
			expect(result.fer).to.equal(1)
		end)

		it("ne modifie jamais l'état reçu, même en cas de succès", function()
			local before = state({ fer = 5 })
			local ok, result =
				Transaction.apply(before, { { kind = "remove", key = "fer", amount = 5 } })
			expect(ok).to.equal(true)
			expect(before.fer).to.equal(5)
			expect(result).never.to.equal(before)
		end)

		it("ne laisse aucune trace d'une opération partielle en cas d'échec", function()
			local before = state({ fer = 3, bois = 1 })
			local ok, reason = Transaction.apply(before, {
				{ kind = "add", key = "bois", amount = 9 },
				{ kind = "remove", key = "fer", amount = 4 },
			})
			expect(ok).to.equal(false)
			expect(string.find(reason, "stock insuffisant", 1, true)).to.be.ok()
			expect(before.bois).to.equal(1)
			expect(before.fer).to.equal(3)
		end)

		it("refuse de passer sous 0 sans rien modifier", function()
			local ok = Transaction.apply(
				{ ecus = 10 },
				{ { kind = "remove", key = "ecus", amount = 11 } }
			)
			expect(ok).to.equal(false)
		end)

		it("refuse le retrait d'une clé absente", function()
			local ok = Transaction.apply({}, { { kind = "remove", key = "epee", amount = 1 } })
			expect(ok).to.equal(false)
		end)

		it("crée une clé absente lors d'un ajout", function()
			local ok, result = Transaction.apply({}, { { kind = "add", key = "cuir", amount = 2 } })
			expect(ok).to.equal(true)
			expect(result.cuir).to.equal(2)
		end)

		it("refuse un montant non entier, nul, négatif, NaN ou infini", function()
			for _, amount in { 1.5, 0, -1, 0 / 0, math.huge, -math.huge } do
				local ok, reason = Transaction.apply(
					{ fer = 10 },
					{ { kind = "add", key = "fer", amount = amount } }
				)
				expect(ok).to.equal(false)
				expect(string.find(reason, "montant invalide", 1, true)).to.be.ok()
			end
		end)

		it("refuse un type d'opération inconnu", function()
			local ok, reason = Transaction.apply(
				{ fer = 1 },
				{ { kind = "transfer", key = "fer", amount = 1 } }
			)
			expect(ok).to.equal(false)
			expect(string.find(reason, "type inconnu", 1, true)).to.be.ok()
		end)

		it("refuse une clé vide ou non textuelle", function()
			expect(Transaction.apply({}, { { kind = "add", key = "", amount = 1 } })).to.equal(
				false
			)
			expect(Transaction.apply({}, { { kind = "add", key = 4, amount = 1 } })).to.equal(false)
		end)

		it("refuse une opération qui n'est pas une table", function()
			local ok = Transaction.apply({}, { "add" })
			expect(ok).to.equal(false)
		end)

		it("refuse un dépassement au-delà de la plus grande quantité sûre", function()
			local max = Transaction.MAX_AMOUNT
			local ok, reason = Transaction.apply(
				{ fer = max },
				{ { kind = "add", key = "fer", amount = 1 } }
			)
			expect(ok).to.equal(false)
			expect(string.find(reason, "dépassement", 1, true)).to.be.ok()
		end)

		it("accepte exactement la plus grande quantité sûre", function()
			local max = Transaction.MAX_AMOUNT
			local ok, result = Transaction.apply(
				{ fer = max - 1 },
				{ { kind = "add", key = "fer", amount = 1 } }
			)
			expect(ok).to.equal(true)
			expect(result.fer).to.equal(max)
		end)

		it("refuse un état corrompu plutôt que de propager la corruption", function()
			expect(Transaction.apply({ fer = 0 / 0 }, {})).to.equal(false)
			expect(Transaction.apply({ fer = -2 }, {})).to.equal(false)
			expect(Transaction.apply({ fer = 1.2 }, {})).to.equal(false)
		end)

		it("refuse un état ou une liste qui ne sont pas des tables", function()
			expect(Transaction.apply("état", {})).to.equal(false)
			expect(Transaction.apply({}, "ops")).to.equal(false)
		end)

		it("renvoie une copie identique pour une liste d'opérations vide", function()
			local before = state({ fer = 4 })
			local ok, result = Transaction.apply(before, {})
			expect(ok).to.equal(true)
			expect(result.fer).to.equal(4)
			expect(result).never.to.equal(before)
		end)

		it("applique les opérations dans l'ordre : un retrait avant l'ajout compte", function()
			local ok = Transaction.apply({ fer = 0 }, {
				{ kind = "remove", key = "fer", amount = 1 },
				{ kind = "add", key = "fer", amount = 1 },
			})
			expect(ok).to.equal(false)
		end)

		it("est déterministe : mêmes entrées, même résultat", function()
			local ops = {
				{ kind = "add", key = "a", amount = 2 },
				{ kind = "remove", key = "b", amount = 1 },
			}
			local _, first = Transaction.apply({ a = 1, b = 3 }, ops)
			local _, second = Transaction.apply({ a = 1, b = 3 }, ops)
			expect(first.a).to.equal(second.a)
			expect(first.b).to.equal(second.b)
		end)

		it("ne touche pas aux clés non concernées par les opérations", function()
			local ok, result = Transaction.apply(
				{ fer = 2, bois = 7 },
				{ { kind = "add", key = "fer", amount = 1 } }
			)
			expect(ok).to.equal(true)
			expect(result.bois).to.equal(7)
		end)
	end)

	describe("conserved", function()
		it("confirme le résultat d'une transaction réussie", function()
			local before = state({ fer = 5, ecus = 20 })
			local ops = {
				{ kind = "remove", key = "fer", amount = 2 },
				{ kind = "add", key = "ecus", amount = 7 },
			}
			local ok, after = Transaction.apply(before, ops)
			expect(ok).to.equal(true)
			expect(Transaction.conserved(before, after, ops)).to.equal(true)
		end)

		it("détecte une valeur créée hors opération", function()
			local before = state({ ecus = 20 })
			local ops = { { kind = "add", key = "ecus", amount = 5 } }
			local forged = state({ ecus = 26 })
			expect(Transaction.conserved(before, forged, ops)).to.equal(false)
		end)

		it("détecte une clé modifiée alors qu'aucune opération ne la vise", function()
			local before = state({ ecus = 20, fer = 1 })
			local after = state({ ecus = 25, fer = 2 })
			local ops = { { kind = "add", key = "ecus", amount = 5 } }
			expect(Transaction.conserved(before, after, ops)).to.equal(false)
		end)

		it("accepte une opération dont les ajouts et retraits s'annulent", function()
			local before = state({ fer = 4 })
			local ops = {
				{ kind = "add", key = "fer", amount = 3 },
				{ kind = "remove", key = "fer", amount = 3 },
			}
			expect(Transaction.conserved(before, state({ fer = 4 }), ops)).to.equal(true)
		end)

		it("refuse une liste d'opérations invalide", function()
			local before = state({ fer = 4 })
			expect(
				Transaction.conserved(
					before,
					state({ fer = 4 }),
					{ { kind = "add", key = "fer", amount = -1 } }
				)
			).to.equal(false)
			expect(
				Transaction.conserved(
					before,
					state({ fer = 4 }),
					{ { kind = "mint", key = "fer", amount = 1 } }
				)
			).to.equal(false)
		end)

		it("refuse un état d'après corrompu (NaN, négatif)", function()
			local before = state({ fer = 4 })
			expect(Transaction.conserved(before, state({ fer = 0 / 0 }), {})).to.equal(false)
			expect(
				Transaction.conserved(
					before,
					state({ fer = -1 }),
					{ { kind = "remove", key = "fer", amount = 5 } }
				)
			).to.equal(false)
		end)

		it("refuse des arguments qui ne sont pas des tables", function()
			expect(Transaction.conserved(nil, {}, {})).to.equal(false)
			expect(Transaction.conserved({}, {}, nil)).to.equal(false)
		end)

		it("traite une clé absente comme une quantité nulle", function()
			local ops = { { kind = "add", key = "cuir", amount = 2 } }
			expect(Transaction.conserved({}, { cuir = 2 }, ops)).to.equal(true)
			expect(Transaction.conserved({}, { cuir = 0 }, ops)).to.equal(false)
		end)

		it("refuse une quantité dont la somme sort de l'intervalle sûr", function()
			local max = Transaction.MAX_AMOUNT
			local before = state({ fer = max })
			local ops = { { kind = "add", key = "fer", amount = 1 } }
			expect(Transaction.conserved(before, state({ fer = max }), ops)).to.equal(false)
		end)
	end)
end
