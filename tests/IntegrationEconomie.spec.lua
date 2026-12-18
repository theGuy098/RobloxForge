--!nocheck
-- Tests d'intégration « économie » : enchaînent les VRAIS modules purs (Loot, LootPity, Auction,
-- TradeSession, Storage, Receipt, DataHealth, Transaction) sur des parcours de joueur simulés.
-- Tout est déterministe : générateur pseudo-aléatoire à graine fixe, horloge injectée.
-- Invariants vérifiés à chaque étape : rien n'apparaît ni ne disparaît (hors taxes), et chaque
-- transfert passe par Transaction.apply (tout ou rien).

local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Loot = Loader.load("logic", "Loot")
local LootPity = Loader.load("logic", "LootPity")
local Auction = Loader.load("logic", "Auction")
local Transaction = Loader.load("logic", "Transaction")
local TradeSession = Loader.load("logic", "TradeSession")
local Storage = Loader.load("logic", "Storage")
local Receipt = Loader.load("logic", "Receipt")
local DataHealth = Loader.load("logic", "DataHealth")
local ChestData = Loader.load("data", "ChestData")
local ArmorData = Loader.load("data", "ArmorData")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")
local MaterialData = Loader.load("data", "MaterialData")
local MonetisationData = Loader.load("data", "MonetisationData")

local HOUR = 3600
local PLAYERS = { "joueurA", "joueurB", "joueurC", "joueurD" }

-- Générateur de Park-Miller : produits < 2^53, donc exact en Luau et identique d'une exécution à l'autre.
local function makeRng(seed)
	local state = seed
	return function(): number
		state = (state * 48271) % 2147483647
		return state / 2147483647
	end
end

local function pick(list, rng)
	return list[math.floor(rng() * #list) + 1]
end

local function copy(value)
	if type(value) ~= "table" then
		return value
	end
	local result = {}
	for key, inner in value do
		result[key] = copy(inner)
	end
	return result
end

-- Somme des valeurs dont la clé commence par `prefix` (ex. toutes les écus : "ecus:").
local function sumPrefix(ledger, prefix)
	local total = 0
	for key, count in ledger do
		if string.sub(key, 1, #prefix) == prefix then
			total += count
		end
	end
	return total
end

-- Clés « goods:<joueur>|... » d'un joueur dont la quantité est positive, triées pour être déterministes.
local function ownedKeys(ledger, playerId)
	local prefix = "goods:" .. playerId .. "|"
	local keys = {}
	for key, count in ledger do
		if string.sub(key, 1, #prefix) == prefix and count > 0 then
			table.insert(keys, string.sub(key, #prefix + 1))
		end
	end
	table.sort(keys)
	return keys
end

-- Ledger de départ : chaque joueur a des écus et quelques matériaux, comme après le tutoriel.
local function startingLedger()
	local ledger = {}
	for _, playerId in PLAYERS do
		ledger[Auction.ecusKey(playerId)] = 2000
		ledger[Auction.goodsKey(playerId, "material:fer_brut")] = 20
	end
	return ledger
end

-- Contexte de butin réel, comme le service le construit à partir des données.
local function lootContext()
	local materials = {}
	for _, material in MaterialData.materials do
		table.insert(materials, { id = material.id, level = material.level })
	end
	return {
		weapons = WeaponCatalog.weapons,
		categories = WeaponCatalog.categories,
		armor = ArmorData.pieces,
		materials = materials,
	}
end

-- Tirage pondéré d'une rareté, sur l'ordre canonique de LootPity.ORDER.
local function rollWeighted(weights, rng)
	local total = 0
	for _, rarity in LootPity.ORDER do
		total += weights[rarity] or 0
	end
	local target = rng() * total
	local acc = 0
	for _, rarity in LootPity.ORDER do
		acc += weights[rarity] or 0
		if target < acc then
			return rarity
		end
	end
	return LootPity.ORDER[#LootPity.ORDER]
end

-- Ouvre un coffre et transforme son contenu en opérations Transaction (écus, matériaux, objets uniques).
-- `nextUid` est un compteur partagé : chaque équipement obtient un identifiant unique.
local function chestOps(reward, playerId, referencePrices, counter)
	local ops = {}
	if reward.ecus > 0 then
		table.insert(ops, { kind = "add", key = Auction.ecusKey(playerId), amount = reward.ecus })
	end
	for _, material in reward.materials do
		local key = "material:" .. material.id
		referencePrices[key] = 100
		table.insert(
			ops,
			{ kind = "add", key = Auction.goodsKey(playerId, key), amount = material.count }
		)
	end
	for _ in reward.equipment do
		counter.uid += 1
		local key = "item:uid-" .. tostring(counter.uid)
		referencePrices[key] = 1000
		table.insert(ops, { kind = "add", key = Auction.goodsKey(playerId, key), amount = 1 })
	end
	return ops
end

return function()
	describe("Économie : butin -> inventaire -> hôtel des ventes -> Transaction", function()
		it("un coffre ouvert crédite exactement son contenu, sans rien créer d'autre", function()
			local rng = makeRng(7)
			local ctx = lootContext()
			local ledger = startingLedger()
			local before = copy(ledger)
			local refs = {}
			local counter = { uid = 0 }
			local reward = Loot.chest(ChestData, "rare", 40, ctx, function()
				return "rare"
			end, rng)
			local ops = chestOps(reward, "joueurA", refs, counter)
			local ok, after = Transaction.apply(ledger, ops)
			expect(ok).to.equal(true)
			expect(Transaction.conserved(before, after, ops)).to.equal(true)
			expect(after[Auction.ecusKey("joueurA")]).to.equal(2000 + reward.ecus)
			expect(#reward.equipment <= ChestData.rarities.rare.equipMax).to.equal(true)
		end)

		it("une même graine produit exactement le même butin, coffre après coffre", function()
			local ctx = lootContext()
			local function run()
				local rng = makeRng(2024)
				local trace = {}
				for index = 1, 30 do
					local reward = Loot.chest(
						ChestData,
						ChestData.order[(index % 4) + 1],
						25 + index,
						ctx,
						function()
							return rollWeighted(ChestData.placement.route, rng)
						end,
						rng
					)
					table.insert(
						trace,
						reward.ecus .. "/" .. #reward.materials .. "/" .. #reward.equipment
					)
				end
				return table.concat(trace, ";")
			end
			expect(run()).to.equal(run())
		end)

		it(
			"un objet unique mis en vente se vend à l'unité et refuse une quantité de deux",
			function()
				local ledger = startingLedger()
				local refs = { ["item:uid-1"] = 1000 }
				local cfg = { referencePrices = refs }
				ledger[Auction.goodsKey("joueurA", "item:uid-1")] = 2
				local state = Auction.empty()
				local refused = Auction.list(state, "joueurA", "item:uid-1", 2, 1000, 10, cfg)
				expect(refused.ok).to.equal(false)
				local accepted = Auction.list(state, "joueurA", "item:uid-1", 1, 1000, 10, cfg)
				expect(accepted.ok).to.equal(true)
			end
		)

		it(
			"la mise en vente retire les objets, les séquestre et prélève la taxe, sans rien perdre",
			function()
				local ledger = startingLedger()
				local cfg = { referencePrices = { ["material:fer_brut"] = 100 } }
				local before = copy(ledger)
				local listed =
					Auction.list(Auction.empty(), "joueurA", "material:fer_brut", 10, 100, 5, cfg)
				expect(listed.ok).to.equal(true)
				local ok, after = Transaction.apply(ledger, listed.transfers)
				expect(ok).to.equal(true)
				expect(Transaction.conserved(before, after, listed.transfers)).to.equal(true)
				expect(after[Auction.goodsKey("joueurA", "material:fer_brut")]).to.equal(10)
				expect(after[Auction.escrowKey(listed.listingId)]).to.equal(10)
				expect(after[Auction.ecusKey("joueurA")]).to.equal(2000 - listed.fee)
				expect(listed.fee >= Auction.DEFAULT_CONFIG.minListingTax).to.equal(true)
			end
		)

		it(
			"un achat partiel paie le brut, verse le net au vendeur et laisse le reste en vente",
			function()
				local ledger = startingLedger()
				local cfg = { referencePrices = { ["material:fer_brut"] = 100 } }
				local state = Auction.empty()
				local listed = Auction.list(state, "joueurA", "material:fer_brut", 10, 100, 5, cfg)
				local listedOk
				listedOk, ledger = Transaction.apply(ledger, listed.transfers)
				expect(listedOk).to.equal(true)
				local before = copy(ledger)
				local bought =
					Auction.buy(listed.state, "joueurB", listed.listingId, 4, 2000, 6, cfg)
				expect(bought.ok).to.equal(true)
				expect(bought.gross).to.equal(400)
				expect(bought.state.listings[listed.listingId].quantity).to.equal(6)
				local applied, after = Transaction.apply(before, bought.transfers)
				expect(applied).to.equal(true)
				expect(Transaction.conserved(before, after, bought.transfers)).to.equal(true)
				-- Le joueur B possédait déjà 20 fer brut : il en reçoit 4 de plus.
				expect(after[Auction.goodsKey("joueurB", "material:fer_brut")]).to.equal(20 + 4)
				expect(after[Auction.ecusKey("joueurB")]).to.equal(2000 - 400)
				expect(after[Auction.ecusKey("joueurA")]).to.equal(
					2000 - listed.fee + 400 - bought.saleTax
				)
			end
		)

		it(
			"un achat refusé (écus insuffisants, propre annonce) ne produit aucun transfert",
			function()
				local cfg = { referencePrices = { ["material:fer_brut"] = 100 } }
				local listed =
					Auction.list(Auction.empty(), "joueurA", "material:fer_brut", 10, 100, 5, cfg)
				local poor = Auction.buy(listed.state, "joueurB", listed.listingId, 10, 999, 6, cfg)
				expect(poor.ok).to.equal(false)
				expect(#poor.transfers).to.equal(0)
				expect(poor.state).to.equal(listed.state)
				local self = Auction.buy(listed.state, "joueurA", listed.listingId, 1, 5000, 6, cfg)
				expect(self.ok).to.equal(false)
				expect(#self.transfers).to.equal(0)
			end
		)

		it(
			"l'expiration rend les objets restants au vendeur et ne rembourse jamais la taxe",
			function()
				local ledger = startingLedger()
				local cfg = { referencePrices = { ["material:fer_brut"] = 100 } }
				local listed =
					Auction.list(Auction.empty(), "joueurA", "material:fer_brut", 8, 100, 0, cfg)
				local listedOk
				listedOk, ledger = Transaction.apply(ledger, listed.transfers)
				expect(listedOk).to.equal(true)
				local ecusAfterListing = ledger[Auction.ecusKey("joueurA")]
				local expired =
					Auction.expire(listed.state, Auction.DEFAULT_CONFIG.durationSeconds - 1)
				expect(#expired.transfers).to.equal(0)
				expired = Auction.expire(listed.state, Auction.DEFAULT_CONFIG.durationSeconds)
				local applied, after = Transaction.apply(ledger, expired.transfers)
				expect(applied).to.equal(true)
				expect(after[Auction.goodsKey("joueurA", "material:fer_brut")]).to.equal(20)
				expect(after[Auction.ecusKey("joueurA")]).to.equal(ecusAfterListing)
				expect(next(expired.state.listings)).to.equal(nil)
			end
		)

		it(
			"sur 500 opérations aléatoires seedées, écus et objets se conservent à chaque étape",
			function()
				local rng = makeRng(90210)
				local ctx = lootContext()
				local cfg = { referencePrices = { ["material:fer_brut"] = 100 } }
				local ledger = startingLedger()
				local auction = Auction.empty()
				local counter = { uid = 0 }
				local now = 1000
				local mintedEcus = 0
				local mintedGoods = 0
				local feesTotal = 0
				local successes = { loot = 0, list = 0, buy = 0, expire = 0 }
				local refusals = 0

				local function totals()
					return sumPrefix(ledger, "ecus:"),
						sumPrefix(ledger, "goods:") + sumPrefix(ledger, "escrow:")
				end

				for step = 1, 500 do
					local roll = rng()
					local before = copy(ledger)
					if roll < 0.2 then
						-- Ouverture d'un coffre par un joueur au hasard, à un niveau variable.
						local player = pick(PLAYERS, rng)
						local rarity = rollWeighted(ChestData.placement.sauvage, rng)
						local reward = Loot.chest(ChestData, rarity, 10 + step % 60, ctx, function()
							return rollWeighted(ChestData.placement.sauvage, rng)
						end, rng)
						local ops = chestOps(reward, player, cfg.referencePrices, counter)
						local ok, result = Transaction.apply(ledger, ops)
						expect(ok).to.equal(true)
						expect(Transaction.conserved(before, result :: any, ops)).to.equal(true)
						ledger = result :: any
						mintedEcus += reward.ecus
						for _, material in reward.materials do
							mintedGoods += material.count
						end
						mintedGoods += #reward.equipment
						successes.loot += 1
					elseif roll < 0.55 then
						-- Mise en vente d'un objet possédé, à un prix dans la fourchette de référence.
						local seller = pick(PLAYERS, rng)
						local keys = ownedKeys(ledger, seller)
						if #keys > 0 then
							local itemKey = pick(keys, rng)
							local have = ledger[Auction.goodsKey(seller, itemKey)]
							local quantity = if string.sub(itemKey, 1, 5) == "item:"
								then 1
								else 1 + math.floor(rng() * have)
							local reference = cfg.referencePrices[itemKey] or 100
							local unitPrice =
								math.max(1, math.floor(reference * (0.5 + rng() * 1.5)))
							local result = Auction.list(
								auction,
								seller,
								itemKey,
								quantity,
								unitPrice,
								now,
								cfg
							)
							if result.ok then
								local applied, after = Transaction.apply(ledger, result.transfers)
								expect(applied).to.equal(true)
								expect(Transaction.conserved(before, after, result.transfers)).to.equal(
									true
								)
								ledger = after
								auction = result.state
								feesTotal += result.fee
								successes.list += 1
							else
								refusals += 1
								expect(result.state).to.equal(auction)
							end
						end
					elseif roll < 0.9 then
						-- Achat d'une annonce active par un autre joueur, quantité aléatoire.
						local buyer = pick(PLAYERS, rng)
						local ids = {}
						for id in auction.listings do
							table.insert(ids, id)
						end
						table.sort(ids)
						if #ids > 0 then
							local listingId = pick(ids, rng)
							local listing = auction.listings[listingId]
							local quantity = 1 + math.floor(rng() * listing.quantity)
							if string.sub(listing.itemKey, 1, 5) == "item:" then
								quantity = 1
							end
							local buyerEcus = ledger[Auction.ecusKey(buyer)] or 0
							local result = Auction.buy(
								auction,
								buyer,
								listingId,
								quantity,
								buyerEcus,
								now,
								cfg
							)
							if result.ok then
								local applied, after = Transaction.apply(ledger, result.transfers)
								expect(applied).to.equal(true)
								expect(Transaction.conserved(before, after, result.transfers)).to.equal(
									true
								)
								ledger = after
								auction = result.state
								feesTotal += result.saleTax
								successes.buy += 1
							else
								refusals += 1
								expect(#result.transfers).to.equal(0)
							end
						end
					else
						-- Le temps passe : les annonces échues reviennent à leur vendeur.
						now += 6 * HOUR
						local result = Auction.expire(auction, now)
						local applied, after = Transaction.apply(ledger, result.transfers)
						expect(applied).to.equal(true)
						expect(Transaction.conserved(before, after, result.transfers)).to.equal(
							true
						)
						ledger = after
						auction = result.state
						successes.expire += 1
					end

					-- Invariant global : écus = départ + butin - taxes ; objets = départ + butin.
					local ecus, goods = totals()
					expect(ecus).to.equal(2000 * #PLAYERS + mintedEcus - feesTotal)
					expect(goods).to.equal(20 * #PLAYERS + mintedGoods)
				end

				-- Le scénario doit réellement exercer chaque étape, sinon il ne prouve rien.
				expect(successes.loot > 20).to.equal(true)
				expect(successes.list > 20).to.equal(true)
				expect(successes.buy > 10).to.equal(true)
				expect(successes.expire > 5).to.equal(true)
				expect(refusals > 0).to.equal(true)
			end
		)

		it(
			"un échange symétrique transfère objets et écus dans les deux sens, et le retour rétablit l'état",
			function()
				local inventories = {
					joueurA = {
						ecus = 300,
						goods = { ["material:fer_brut"] = 5, ["item:uid-9"] = 1 },
					},
					joueurB = { ecus = 50, goods = { ["material:cuir"] = 4 } },
				}
				local session = TradeSession.create("t1", "joueurA", "joueurB", 100).session
				session = TradeSession.setOffer(session, "joueurA", {
					items = {
						{ key = "material:fer_brut", quantity = 3 },
						{ key = "item:uid-9", quantity = 1 },
					},
					ecus = 120,
				}, 101, inventories).session
				session = TradeSession.setOffer(session, "joueurB", {
					items = { { key = "material:cuir", quantity = 2 } },
					ecus = 0,
				}, 102, inventories).session
				session = TradeSession.lock(session, "joueurA", 103, inventories).session
				session = TradeSession.lock(session, "joueurB", 104, inventories).session
				expect(session.state).to.equal("locked")
				session = TradeSession.confirm(session, "joueurA", 105, inventories).session
				session = TradeSession.confirm(session, "joueurB", 106, inventories).session
				expect(session.state).to.equal("confirmed")

				local settled = TradeSession.settle(session, 107, inventories)
				expect(settled.ok).to.equal(true)
				local ledger = {}
				for playerId, inv in inventories do
					ledger[Auction.ecusKey(playerId)] = inv.ecus
					for key, count in inv.goods do
						ledger[Auction.goodsKey(playerId, key)] = count
					end
				end
				local before = copy(ledger)
				local applied, after = Transaction.apply(ledger, settled.ops)
				expect(applied).to.equal(true)
				expect(Transaction.conserved(before, after, settled.ops)).to.equal(true)
				expect(after[Auction.goodsKey("joueurB", "material:fer_brut")]).to.equal(3)
				expect(after[Auction.goodsKey("joueurA", "material:cuir")]).to.equal(2)
				expect(after[Auction.ecusKey("joueurB")]).to.equal(50 + 120)
				expect(after[Auction.ecusKey("joueurA")]).to.equal(300 - 120)
				expect(after[Auction.goodsKey("joueurB", "item:uid-9")]).to.equal(1)

				-- Le même échange à l'envers, depuis l'état final, rend exactement l'état de départ.
				local back = TradeSession.create("t2", "joueurA", "joueurB", 200).session
				local invAfter = {
					joueurA = {
						ecus = 300 - 120 + 0,
						goods = { ["material:cuir"] = 2, ["material:fer_brut"] = 2 },
					},
					joueurB = {
						ecus = 170,
						goods = {
							["material:fer_brut"] = 3,
							["item:uid-9"] = 1,
							["material:cuir"] = 2,
						},
					},
				}
				back = TradeSession.setOffer(back, "joueurB", {
					items = {
						{ key = "material:fer_brut", quantity = 3 },
						{ key = "item:uid-9", quantity = 1 },
					},
					ecus = 120,
				}, 201, invAfter).session
				back = TradeSession.setOffer(back, "joueurA", {
					items = { { key = "material:cuir", quantity = 2 } },
					ecus = 0,
				}, 202, invAfter).session
				back = TradeSession.lock(back, "joueurA", 203, invAfter).session
				back = TradeSession.lock(back, "joueurB", 204, invAfter).session
				back = TradeSession.confirm(back, "joueurA", 205, invAfter).session
				back = TradeSession.confirm(back, "joueurB", 206, invAfter).session
				local reverse = TradeSession.settle(back, 207, invAfter)
				expect(reverse.ok).to.equal(true)
				local restoredOk, restored = Transaction.apply(after, reverse.ops)
				expect(restoredOk).to.equal(true)
				-- Chaque clé d'origine (écus et objets) revient à sa valeur de départ, sans rien de plus.
				for key, value in before do
					expect(restored[key] or 0).to.equal(value)
				end
				expect(restored[Auction.goodsKey("joueurA", "material:fer_brut")]).to.equal(5)
				expect(restored[Auction.ecusKey("joueurA")]).to.equal(300)
			end
		)

		it(
			"modifier une offre après verrouillage rouvre les deux verrous et annule les confirmations",
			function()
				local inv = {
					joueurA = { ecus = 100, goods = {} },
					joueurB = { ecus = 100, goods = {} },
				}
				local session = TradeSession.create("t3", "joueurA", "joueurB", 0).session
				session = TradeSession.setOffer(
					session,
					"joueurA",
					{ items = {}, ecus = 10 },
					1,
					inv
				).session
				session = TradeSession.lock(session, "joueurA", 2, inv).session
				session = TradeSession.lock(session, "joueurB", 3, inv).session
				session = TradeSession.confirm(session, "joueurA", 4, inv).session
				expect(session.a.confirmed).to.equal(true)
				local changed =
					TradeSession.setOffer(session, "joueurB", { items = {}, ecus = 20 }, 5, inv)
				expect(changed.ok).to.equal(true)
				expect(changed.session.state).to.equal("open")
				expect(changed.session.a.locked).to.equal(false)
				expect(changed.session.a.confirmed).to.equal(false)
				expect(changed.session.b.locked).to.equal(false)
				-- Une simple répétition de la même offre ne réouvre rien.
				local repeated = TradeSession.setOffer(
					changed.session,
					"joueurB",
					{ items = {}, ecus = 20 },
					6,
					inv
				)
				expect(repeated.ok).to.equal(true)
				expect(repeated.session.state).to.equal("open")
			end
		)

		it("une session inactive pendant 60 secondes expire et ne transfère plus rien", function()
			local inv = {
				joueurA = { ecus = 100, goods = { ["material:cuir"] = 1 } },
				joueurB = { ecus = 100, goods = {} },
			}
			local session = TradeSession.create("t4", "joueurA", "joueurB", 0).session
			session = TradeSession.setOffer(session, "joueurA", {
				items = { { key = "material:cuir", quantity = 1 } },
				ecus = 0,
			}, 10, inv).session
			local late = TradeSession.settle(session, 10 + 60, inv)
			expect(late.ok).to.equal(false)
			expect(#late.ops).to.equal(0)
			expect(late.session.state).to.equal("cancelled")
		end)

		it(
			"le coffre de maison compte les emplacements et refuse le dépassement sans changer l'état",
			function()
				local state = { ["sac:cuir"] = 250, ["sac:uid-3"] = 1 }
				local total = Storage.total(state, "cuir")
				-- 150 objets occupent 2 emplacements (piles de 99) : un coffre à 1 emplacement refuse le dépôt.
				local refused, reason = Storage.deposit(state, "cuir", 150, 1)
				expect(refused).to.equal(nil)
				expect(string.find(reason :: string, "coffre plein", 1, true) ~= nil).to.equal(true)
				expect(state["sac:cuir"]).to.equal(250)
				-- Avec 2 emplacements, le même dépôt passe, et le total sac + coffre ne bouge pas.
				local nextState = Storage.deposit(state, "cuir", 150, 2)
				expect(nextState ~= nil).to.equal(true)
				expect(Storage.total(nextState :: any, "cuir")).to.equal(total)
				expect(Storage.slotsUsed(nextState :: any, "coffre")).to.equal(2)
				expect(Storage.slotsUsed(nextState :: any, "sac")).to.equal(2 + 1)
			end
		)

		it(
			"sur 200 transferts sac/coffre seedés, le total de chaque objet est conservé",
			function()
				local rng = makeRng(555)
				local state = { ["sac:fer_brut"] = 400, ["sac:cuir"] = 120, ["sac:uid-5"] = 1 }
				local keys = { "fer_brut", "cuir", "uid-5" }
				local totals = {}
				for _, key in keys do
					totals[key] = Storage.total(state, key)
				end
				local moved = 0
				for _ = 1, 200 do
					local key = pick(keys, rng)
					local amount = 1 + math.floor(rng() * 60)
					local nextState, reason
					if rng() < 0.5 then
						nextState, reason = Storage.deposit(state, key, amount, 6)
					else
						nextState, reason = Storage.withdraw(state, key, amount)
					end
					if nextState ~= nil then
						state = nextState
						moved += 1
					else
						expect(type(reason)).to.equal("string")
					end
					for _, check in keys do
						expect(Storage.total(state, check)).to.equal(totals[check])
						expect(Storage.slotsUsed(state, "coffre") <= 6).to.equal(true)
					end
				end
				expect(moved > 50).to.equal(true)
			end
		)

		it("l'inventaire trié par rang puis par nom reste stable d'un appel à l'autre", function()
			local state = { ["sac:cuir"] = 3, ["sac:fer_brut"] = 9, ["sac:uid-5"] = 1 }
			local rank = function(key: string): number
				return if key == "uid-5" then 0 else 1
			end
			local first = Storage.list(state, "sac", rank)
			local second = Storage.list(state, "sac", rank)
			expect(first[1].key).to.equal("uid-5")
			expect(first[2].key).to.equal("cuir")
			expect(first[3].slots).to.equal(1)
			expect(#first).to.equal(#second)
			for index in first do
				expect(first[index].key).to.equal(second[index].key)
			end
		end)

		it("un reçu d'achat accorde un produit une seule fois, même rejoué", function()
			local ids = { teinture_braise = 1001, passe_saison = 1006 }
			local saved = {}
			for key, id in ids do
				saved[key] = MonetisationData.products[key].productId
				MonetisationData.products[key].productId = id
			end
			local ok, err = pcall(function()
				local receipt = { PurchaseId = "achat-1", PlayerId = 42, ProductId = 1001 }
				local decision, state1, grant = Receipt.process(Receipt.empty(), receipt)
				expect(decision).to.equal("granted")
				expect(grant).to.equal("teinture_braise")
				local again, state2 = Receipt.process(state1, receipt)
				expect(again).to.equal("already")
				expect(Receipt.serialize(state2)).to.equal(Receipt.serialize(state1))
				local restored = Receipt.deserialize(Receipt.serialize(state1))
				expect(restored ~= nil).to.equal(true)
				expect(Receipt.serialize(restored :: any)).to.equal(Receipt.serialize(state1))
				-- Un passe de saison exige une saison ; sans elle, le reçu est refusé sans accord.
				local seasonReceipt = { PurchaseId = "achat-2", PlayerId = 42, ProductId = 1006 }
				expect(Receipt.process(state1, seasonReceipt, nil)).to.equal("retry")
				expect(Receipt.process(state1, seasonReceipt, "saison1")).to.equal("granted")
				-- Un produit inconnu n'est jamais accordé.
				expect(
					Receipt.process(
						state1,
						{ PurchaseId = "achat-3", PlayerId = 42, ProductId = 9999 }
					)
				).to.equal("unknown")
			end)
			for key, id in saved do
				MonetisationData.products[key].productId = id
			end
			if not ok then
				error(err, 0)
			end
		end)

		it(
			"le profil d'un joueur issu de la simulation est sain : DataHealth ne répare rien",
			function()
				local ledger = startingLedger()
				ledger[Auction.ecusKey("joueurA")] = 1234
				local profile = {
					level = 12,
					xp = 3400,
					ecus = ledger[Auction.ecusKey("joueurA")],
					unspentPoints = 0,
					forgeLevel = 1,
					forgeXp = 0,
					classChangedAt = 0,
					createdAt = 1700000000,
					lastSeen = 1700000500,
					introSeen = true,
					stats = { force = 3 },
					materials = { fer_brut = 20 },
					consumables = {},
					items = {},
					books = {},
					skills = {},
					vip = { active = false, expiresAt = 0 },
					matchmaking = { equipmentScore = 0, questScore = 0, category = "cendre" },
					discovered = {},
					quests = { active = {}, done = {} },
				}
				local report = DataHealth.inspect(profile)
				expect(report.ok).to.equal(true)
				expect(#report.problems).to.equal(0)
			end
		)

		it("un solde d'écus négatif est réparé à zéro, jamais augmenté", function()
			local corrupted = {
				level = 3,
				xp = 10,
				ecus = -500,
				unspentPoints = 0,
				forgeLevel = 1,
				forgeXp = 0,
				classChangedAt = 0,
				createdAt = 1,
				lastSeen = 1,
				introSeen = true,
				stats = {},
				materials = {},
				consumables = {},
				items = {},
				books = {},
				skills = {},
				vip = { active = false, expiresAt = 0 },
				matchmaking = { equipmentScore = 0, questScore = 0, category = "cendre" },
				discovered = {},
				quests = { active = {}, done = {} },
			}
			local repaired, repairs = DataHealth.repair(corrupted)
			expect(repaired.ecus).to.equal(0)
			expect(corrupted.ecus).to.equal(-500)
			expect(#repairs > 0).to.equal(true)
			expect(DataHealth.inspect(repaired).ok).to.equal(true)
		end)

		it(
			"la garantie de pitié fait tomber une rareté au plus tard à son plafond, même sur 2000 coffres",
			function()
				local rng = makeRng(31337)
				local config = LootPity.DEFAULT_CONFIG
				local rankOf = { commun = 1, rare = 2, epique = 3, legendaire = 4 }
				local counters = {}
				local streak = { rare = 0, epique = 0, legendaire = 0 }
				local longest = { rare = 0, epique = 0, legendaire = 0 }
				for _ = 1, 2000 do
					-- Les poids du coffre sont ajustés par l'historique du joueur, puis le tirage est fait.
					local weights = LootPity.adjust(ChestData.placement.cache, counters, config)
					local rarity = rollWeighted(weights, rng)
					counters = LootPity.update(counters, rarity, config)
					-- Une série « sans cette rareté » se termine dès qu'une rareté égale ou supérieure tombe.
					for tracked in streak do
						if rankOf[rarity] >= rankOf[tracked] then
							streak[tracked] = 0
						else
							streak[tracked] += 1
						end
						longest[tracked] = math.max(longest[tracked], streak[tracked])
					end
				end
				for tracked, spec in config do
					expect(longest[tracked] <= spec.hard).to.equal(true)
				end
				-- Sans pitié la série dépasserait vite le plafond de la légendaire : la garantie doit avoir joué.
				expect(longest.legendaire > 0).to.equal(true)
				-- Le codage de l'état survit à un aller-retour, et un champ abîmé repart à 0.
				local encoded = LootPity.encode(counters, config)
				expect(LootPity.decode(encoded, config).rare).to.equal(counters.rare)
				expect(LootPity.decode("abc", config).rare).to.equal(0)
			end
		)
	end)
end
