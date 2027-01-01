--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ChantierData = Loader.load("data", "ChantierData")
local Chantier = Loader.load("logic", "Chantier")
local Transaction = Loader.load("logic", "Transaction")
local WorldState = Loader.load("logic", "WorldState")
local Textes = Loader.load("data", "textes/Chantier")
local Monde = Loader.load("data", "textes/Monde")

local ID = "pas_des_roseaux"
local KEY = Chantier.counterKey(ID, "pierre")

-- Un sac, et un état commun dont l'écriture peut tomber en panne.
local function setup(held)
	local world = { bag = { pierre_grise = held }, down = false, docs = {}, time = 1000 }
	local store = {
		get = function(key)
			return not world.down, world.docs[key]
		end,
		update = function(key, transform)
			if world.down then
				return false
			end
			world.docs[key] = transform(world.docs[key]) or world.docs[key]
			return true, world.docs[key]
		end,
	}
	world.node = WorldState.newNode({
		serverId = "a",
		now = function()
			return world.time
		end,
		domains = {
			chantiers = { store = store, shards = 1, flushSeconds = 60, retentionSeconds = 86400 },
		},
	})
	world.io = {
		bag = function()
			return world.bag
		end,
		take = function(_, ops)
			local ok, result = Transaction.apply(world.bag, ops)
			if ok then
				world.bag = result
			end
			return ok
		end,
		read = function(need)
			return world.node.total("chantiers", Chantier.counterKey(ID, need))
		end,
	}
	function world.give(amount)
		local gift, why = Chantier.donate(ID, "pierre", "pierre_grise", amount, world.io)
		if gift then
			world.node.add("chantiers", KEY, gift.accepted)
		end
		return gift, why
	end
	return world
end

return function()
	describe("ChantierPage", function()
		it("don tout ou rien : un refus ne retire rien et ne compte rien", function()
			local world = setup(10)
			local gift, why = world.give(11)
			expect(gift).to.equal(nil)
			expect(why).to.equal("not_enough")
			expect(world.bag.pierre_grise).to.equal(10)
			expect(world.node.total("chantiers", KEY)).to.equal(0)
			world.io.take = function()
				return false
			end
			expect(select(2, world.give(5))).to.equal("not_enough")
			expect(world.node.total("chantiers", KEY)).to.equal(0)
		end)

		it("ne compte jamais un don deux fois, même si l'écriture échoue", function()
			local world = setup(10)
			assert(world.give(10), "don refusé")
			expect((world.give(10))).to.equal(nil) -- la demande répétée ne trouve plus rien
			world.down = true
			world.node.flush("chantiers")
			expect(world.node.total("chantiers", KEY)).to.equal(10)
			world.down = false
			for _ = 1, 3 do
				world.node.flush("chantiers")
				world.node.refresh("chantiers")
			end
			expect(world.node.total("chantiers", KEY)).to.equal(10)
			expect(world.bag.pierre_grise or 0).to.equal(0)
		end)

		it("ne propose que ce qui sert, dans la limite du besoin", function()
			local bags = {
				materials = { pierre_grise = 900, bois_clair = 3, metal_fer = 5 },
				consumables = { plat_soupe = 2, potion = 4 },
			}
			local function offers(got)
				local list = {}
				local progress = Chantier.progress(ID, function(key)
					return got[key] or 0
				end)
				for _, offer in Chantier.offers(ID, progress, bags) do
					list[offer.item] = offer.amount
				end
				return list
			end
			local open = offers({})
			expect(open.pierre_grise).to.equal(ChantierData.MAX_PER_GIFT)
			expect(open.bois_clair).to.equal(3)
			expect(open.plat_soupe).to.equal(2)
			expect(open.metal_fer).to.equal(nil)
			expect(open.potion).to.equal(nil)
			expect(offers({ pierre = 29990 }).pierre_grise).to.equal(10)
			expect(offers({ pierre = 30000 }).pierre_grise).to.equal(nil)
		end)

		it("a les mêmes textes en français et en anglais", function()
			local function formats(text)
				local found = {}
				for format in string.gmatch(text, "%%[ds%%]") do
					table.insert(found, format)
				end
				return table.concat(found)
			end
			for key, text in Textes.fr do
				assert(Textes.en[key], "sans anglais : " .. key)
				expect(formats(Textes.en[key])).to.equal(formats(text))
				expect(Monde.fr[key]).to.equal(nil)
			end
			for key in Textes.en do
				assert(Textes.fr[key], "sans français : " .. key)
			end
			for _, chantier in ChantierData.list do
				assert(Monde.fr["monde_chantier_" .. chantier.id], "chantier sans nom")
				for _, need in chantier.needs do
					assert(Monde.en["monde_besoin_" .. need.key], "besoin sans nom")
				end
			end
		end)
	end)
end
