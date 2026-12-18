--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local HouseFlow = Loader.load("logic", "HouseFlow")
local HousePlan = Loader.load("logic", "HousePlan")
local HouseData = Loader.load("data", "HouseData")

-- Portefeuille de test : maison de base, sans écus ni objets sauf ce qui est précisé.
local function wallet(overrides)
	local base = {
		layout = HousePlan.empty(1),
		ecus = 0,
		materials = {},
		storage = {},
	}
	for key, value in overrides or {} do
		base[key] = value
	end
	return base
end

-- Première cellule où HousePlan accepte le meuble (balayage déterministe).
local function firstCell(layout, itemId, rot)
	for x = 0, 19 do
		for z = 0, 19 do
			if HousePlan.place(layout, itemId, { x = x, z = z }, rot) ~= nil then
				return { x = x, z = z }
			end
		end
	end
	error("aucune cellule valide pour " .. itemId)
end

-- Compare deux tables de quantités, clé par clé (sans tenir compte de l'ordre).
local function sameCounts(a, b)
	for key, count in a do
		if b[key] ~= count then
			return false
		end
	end
	for key, count in b do
		if a[key] ~= count then
			return false
		end
	end
	return true
end

local function countOf(map, key)
	return map[key] or 0
end

return function()
	describe("HouseFlow : pose et débit des coûts", function()
		it("pose un meuble et débite ses écus et ses matériaux", function()
			local start = wallet({
				ecus = 500,
				materials = { fer_brut = 10, planche_cendre = 5 },
			})
			local cell = firstCell(start.layout, "forge_etabli", 0)
			local after, reason = HouseFlow.place(start, "forge_etabli", cell, 0)
			expect(reason).to.equal(nil)
			expect(after.ecus).to.equal(320)
			expect(countOf(after.materials, "fer_brut")).to.equal(4)
			expect(countOf(after.materials, "planche_cendre")).to.equal(1)
			expect(#after.layout.items).to.equal(1)
		end)

		it("refuse une pose sans assez d'écus et ne débite rien", function()
			local start = wallet({
				ecus = 100,
				materials = { fer_brut = 10, planche_cendre = 5 },
			})
			local cell = firstCell(start.layout, "forge_etabli", 0)
			local after, reason = HouseFlow.place(start, "forge_etabli", cell, 0)
			expect(after).to.equal(nil)
			expect(reason ~= nil).to.equal(true)
			expect(start.ecus).to.equal(100)
			expect(sameCounts(start.materials, { fer_brut = 10, planche_cendre = 5 })).to.equal(
				true
			)
		end)

		it("refuse une pose si un seul matériau du coût manque", function()
			local start = wallet({
				ecus = 500,
				materials = { fer_brut = 10, planche_cendre = 3 },
			})
			local cell = firstCell(start.layout, "forge_etabli", 0)
			local after = HouseFlow.place(start, "forge_etabli", cell, 0)
			expect(after).to.equal(nil)
			expect(start.ecus).to.equal(500)
			expect(countOf(start.materials, "planche_cendre")).to.equal(3)
		end)

		it("ne modifie jamais le portefeuille reçu, même en cas de succès", function()
			local start = wallet({
				ecus = 500,
				materials = { fer_brut = 10, planche_cendre = 5 },
			})
			local cell = firstCell(start.layout, "forge_etabli", 0)
			HouseFlow.place(start, "forge_etabli", cell, 0)
			expect(start.ecus).to.equal(500)
			expect(#start.layout.items).to.equal(0)
		end)

		it("refuse un meuble inconnu", function()
			local start = wallet({ ecus = 999 })
			local after, reason = HouseFlow.place(start, "meuble_inexistant", { x = 0, z = 0 }, 0)
			expect(after).to.equal(nil)
			expect(reason).to.equal("meuble inconnu")
		end)

		it("refuse une pose hors de la pièce, à gauche et à droite", function()
			local start = wallet({ ecus = 999, materials = { fer_brut = 99, planche_cendre = 99 } })
			local left = HouseFlow.place(start, "forge_etabli", { x = -1, z = 0 }, 0)
			expect(left).to.equal(nil)
			-- Le meuble fait 4 cellules de large : posé en x = 19, il dépasse la pièce de 20 cellules.
			local right = HouseFlow.place(start, "forge_etabli", { x = 19, z = 0 }, 0)
			expect(right).to.equal(nil)
		end)

		it("refuse de poser un meuble sur la porte et ne débite rien", function()
			local start = wallet({ ecus = 999, materials = { fer_brut = 99, planche_cendre = 99 } })
			-- Le seuil est sur le bord avant (z = 19) : un meuble posé là le recouvre.
			local after, reason = HouseFlow.place(start, "forge_enclume", { x = 9, z = 18 }, 0)
			expect(after).to.equal(nil)
			expect(reason).to.equal("bloque la porte")
			expect(start.ecus).to.equal(999)
		end)

		it("ne rembourse rien quand on retire un meuble", function()
			local start = wallet({ ecus = 500, materials = { fer_brut = 10, planche_cendre = 5 } })
			local placed = HouseFlow.place(
				start,
				"forge_etabli",
				firstCell(start.layout, "forge_etabli", 0),
				0
			)
			local removed = HouseFlow.remove(placed, 1)
			expect(removed.ecus).to.equal(320)
			expect(#removed.layout.items).to.equal(0)
		end)

		it("déplacer un meuble ne coûte rien", function()
			local start = wallet({ ecus = 500, materials = { fer_brut = 10, planche_cendre = 5 } })
			local placed = HouseFlow.place(
				start,
				"forge_etabli",
				firstCell(start.layout, "forge_etabli", 0),
				0
			)
			local target = { x = 0, z = 0 }
			local moved = HouseFlow.move(placed, 1, target, 0)
			if moved == nil then
				-- Position de départ déjà occupée par le meuble lui-même : on cherche une autre case libre.
				target = firstCell(HousePlan.remove(placed.layout, 1), "forge_etabli", 0)
				moved = HouseFlow.move(placed, 1, target, 0)
			end
			expect(moved ~= nil).to.equal(true)
			expect(moved.ecus).to.equal(320)
			expect(countOf(moved.materials, "fer_brut")).to.equal(4)
		end)

		it("un déplacement refusé garde le plan d'origine", function()
			local start = wallet({ ecus = 500, materials = { fer_brut = 10, planche_cendre = 5 } })
			local placed = HouseFlow.place(
				start,
				"forge_etabli",
				firstCell(start.layout, "forge_etabli", 0),
				0
			)
			local original = placed.layout.items[1]
			local moved, reason = HouseFlow.move(placed, 1, { x = 9, z = 18 }, 0)
			expect(moved).to.equal(nil)
			expect(reason ~= nil).to.equal(true)
			expect(placed.layout.items[1].x).to.equal(original.x)
			expect(placed.layout.items[1].z).to.equal(original.z)
		end)

		it("retirer un meuble inexistant est refusé", function()
			local start = wallet({ ecus = 1 })
			local after, reason = HouseFlow.remove(start, 1)
			expect(after).to.equal(nil)
			expect(reason).to.equal("meuble introuvable")
		end)

		it("est déterministe : mêmes entrées, même résultat", function()
			local start = wallet({ ecus = 500, materials = { fer_brut = 10, planche_cendre = 5 } })
			local cell = firstCell(start.layout, "forge_etabli", 0)
			local first = HouseFlow.place(start, "forge_etabli", cell, 0)
			local second = HouseFlow.place(start, "forge_etabli", cell, 0)
			expect(first.ecus).to.equal(second.ecus)
			expect(sameCounts(first.materials, second.materials)).to.equal(true)
			expect(first.layout.items[1].x).to.equal(second.layout.items[1].x)
		end)
	end)

	describe("HouseFlow : coffre", function()
		it("range des objets du sac dans le coffre sans en créer ni en perdre", function()
			local start = wallet({ materials = { planche_cendre = 50 } })
			local after, reason = HouseFlow.deposit(start, "planche_cendre", 20)
			expect(reason).to.equal(nil)
			expect(countOf(after.materials, "planche_cendre")).to.equal(30)
			expect(countOf(after.storage, "planche_cendre")).to.equal(20)
			expect(
				countOf(after.materials, "planche_cendre")
					+ countOf(after.storage, "planche_cendre")
			).to.equal(50)
		end)

		it("refuse un dépôt supérieur au sac et ne change rien", function()
			local start = wallet({ materials = { planche_cendre = 50 } })
			local after, reason = HouseFlow.deposit(start, "planche_cendre", 51)
			expect(after).to.equal(nil)
			expect(reason ~= nil).to.equal(true)
			expect(countOf(start.materials, "planche_cendre")).to.equal(50)
			expect(next(start.storage)).to.equal(nil)
		end)

		it("refuse un retrait d'un objet absent du coffre", function()
			local start = wallet({ storage = { fer_brut = 5 } })
			local after, reason = HouseFlow.withdraw(start, "planche_cendre", 1)
			expect(after).to.equal(nil)
			expect(reason ~= nil).to.equal(true)
			expect(start.storage.fer_brut).to.equal(5)
		end)

		it("un retrait supérieur au stock est refusé : aucune duplication", function()
			local start = wallet({ storage = { fer_brut = 5 }, materials = {} })
			local after = HouseFlow.withdraw(start, "fer_brut", 6)
			expect(after).to.equal(nil)
			expect(start.storage.fer_brut).to.equal(5)
			expect(next(start.materials)).to.equal(nil)
		end)

		it("un retrait exact vide la clé du coffre et ajoute au sac", function()
			local start = wallet({ storage = { fer_brut = 5 } })
			local after = HouseFlow.withdraw(start, "fer_brut", 5)
			expect(after.storage.fer_brut).to.equal(nil)
			expect(after.materials.fer_brut).to.equal(5)
		end)

		it("refuse un dépôt qui dépasse la capacité du coffre en emplacements", function()
			-- Le coffre de base a 60 emplacements de 99 objets : 5 940 objets du même type le remplissent.
			local start = wallet({ materials = { planche_cendre = 6000, fer_brut = 1 } })
			local full = HouseFlow.deposit(start, "planche_cendre", 5940)
			expect(full ~= nil).to.equal(true)
			expect(HouseFlow.storageSlots(full)).to.equal(HouseData.tiers[1].storage)
			local refused, reason = HouseFlow.deposit(full, "fer_brut", 1)
			expect(refused).to.equal(nil)
			expect(reason ~= nil).to.equal(true)
			expect(full.storage.planche_cendre).to.equal(5940)
		end)

		it("accepte un dépôt exactement au plafond et refuse un objet de plus", function()
			local start = wallet({ materials = { planche_cendre = 5941 } })
			local over, reason = HouseFlow.deposit(start, "planche_cendre", 5941)
			expect(over).to.equal(nil)
			expect(reason ~= nil).to.equal(true)
			local exact = HouseFlow.deposit(start, "planche_cendre", 5940)
			expect(exact ~= nil).to.equal(true)
			expect(exact.materials.planche_cendre).to.equal(1)
		end)

		it("refuse un montant nul, négatif ou fractionnaire", function()
			local start = wallet({ materials = { fer_brut = 10 }, storage = { fer_brut = 10 } })
			for _, amount in { 0, -3, 1.5 } do
				expect(HouseFlow.deposit(start, "fer_brut", amount)).to.equal(nil)
				expect(HouseFlow.withdraw(start, "fer_brut", amount)).to.equal(nil)
			end
			expect(start.materials.fer_brut).to.equal(10)
			expect(start.storage.fer_brut).to.equal(10)
		end)

		it("refuse un identifiant d'objet contenant le séparateur", function()
			local start = wallet({ materials = { ["a:b"] = 3 } })
			expect(HouseFlow.deposit(start, "a:b", 1)).to.equal(nil)
		end)

		it("refuse un transfert vers le coffre quand le niveau de maison est inconnu", function()
			local start = wallet({ materials = { fer_brut = 3 } })
			start.layout = { tier = 9, items = {} }
			local after, reason = HouseFlow.deposit(start, "fer_brut", 1)
			expect(after).to.equal(nil)
			expect(reason).to.equal("niveau de maison inconnu")
		end)
	end)
end
