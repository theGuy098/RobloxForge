--!nocheck
-- Relecture « argent et objets » des guildes de joueurs et des boutiques louées.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Boutique = Loader.load("logic", "BoutiqueLouee")
local Guilde = Loader.load("logic", "GuildeJoueurs")
local Regles = Loader.load("data", "GuildeJoueursData")
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")

local schema = DataSchema.new(PlayerDefaults)

local function epee()
	return { defId = "epees_001", itemLevel = 1, rarity = "rare", power = 12, damaged = false }
end

local function profil()
	local data = schema.default(0)
	data.ecus = 10000
	return data
end

-- Sac au plafond du schéma : plus aucun objet unique n'y entre.
local function remplir(data)
	for i = 1, DataSchema.MAX_ITEMS do
		data.items["plein" .. i] = epee()
	end
end

-- Le vrai service sous Lune, réduit à la reprise d'une opération en attente.
local function service(data, flushOk)
	local fs = require("@lune/fs")
	local luau = require("@lune/luau")
	local player = { UserId = 1, DisplayName = "Joueur1" }
	local ecrits = {}
	local rien = { pushInitial = function() end }
	local doublures = {
		["src/server/services/AuditLog"] = { record = function() end },
		["src/server/services/ProgressionService"] = rien,
		["src/server/services/ForgeService"] = rien,
		["src/server/services/CraftingService"] = rien,
		["src/server/services/ClassService"] = rien,
		["src/server/services/TradeGel"] = {},
		["src/server/persistence/DataService"] = {
			get = function()
				return data
			end,
			flush = function()
				return flushOk
			end,
		},
		["src/server/remotes/RemoteService"] = { on = function() end, push = function() end },
	}
	local function noeud(chemin)
		return setmetatable({ chemin = chemin }, {
			__index = function(_, cle)
				if cle == "Parent" then
					return noeud((string.gsub(chemin, "/[^/]+$", "")))
				elseif cle == "WaitForChild" then
					return function(_, nom)
						return noeud(chemin .. "/" .. nom)
					end
				end
				return noeud(chemin .. "/" .. cle)
			end,
		})
	end
	local services = {
		ReplicatedStorage = {
			WaitForChild = function()
				return noeud("src/shared")
			end,
		},
		Players = {
			PlayerRemoving = { Connect = function() end },
			GetPlayerByUserId = function() end,
			GetPlayers = function()
				return { player }
			end,
		},
	}
	local module = luau.load(fs.readFile("src/server/services/GuildeJoueursService.lua"), {
		debugName = "GuildeJoueursService",
		injectGlobals = true,
		environment = {
			game = {
				GetService = function(_, name)
					return services[name]
				end,
			},
			script = noeud("src/server/services/GuildeJoueursService"),
			require = function(target)
				return doublures[target.chemin] or require("../" .. target.chemin)
			end,
			task = { spawn = function() end, wait = function() end },
		},
	})()
	module.start({
		store = {
			get = function()
				return true, nil
			end,
			update = function(key, transform)
				table.insert(ecrits, key)
				return true, transform(nil)
			end,
		},
		now = function()
			return 1000
		end,
		filter = function(text)
			return text
		end,
		newId = function()
			return "g"
		end,
	})
	return module, ecrits
end

return function()
	describe("boutiques louées", function()
		it("un numéro d'étal écrit autrement ne crée pas un étal de plus", function()
			for _, faux in { "e01", "e004", "e0000000000001" } do
				expect(Boutique.rent("val_daube", faux)).to.equal(nil)
				local data = profil()
				local op, reason = Boutique.begin(
					data,
					"1",
					{ kind = "rent", town = "val_daube", stall = faux, name = "Caché" },
					1000
				)
				expect(op).to.equal(nil)
				expect(reason).to.equal("unknown_stall")
				expect(data.ecus).to.equal(10000)
			end
		end)
	end)

	-- MarketService réécrit `data.market` avec ce qu'il a en mémoire : rien de la guilde ne doit y passer.
	describe("coffre de guilde, sac plein", function()
		it("retrait accordé : l'objet attend dans les intentions, puis entre au sac", function()
			local data = profil()
			local op = Guilde.begin(
				data,
				1,
				{ kind = "withdraw", guild = "g", itemKey = "item:g1-1", quantity = 1 },
				Regles,
				1000
			)
			remplir(data)
			local reponse = { ok = true, detail = epee() }
			Guilde.settle(data, op.id, reponse, "aureval", 4)
			expect(data.market).to.equal(nil)
			expect(data.guildOutbox.ops[op.id]).to.be.ok()
			data.items.plein1 = nil
			expect(Guilde.settle(data, op.id, reponse, "aureval", 4)).to.equal(true)
			expect(data.items["g1-1"].power).to.equal(12)
			expect(data.guildOutbox.ops[op.id]).to.equal(nil)
		end)

		it(
			"dépôt refusé : l'objet n'est pas perdu, il revient quand il y a de la place",
			function()
				local data = profil()
				data.items.u1 = epee()
				local op = Guilde.begin(
					data,
					1,
					{ kind = "deposit", guild = "g", itemKey = "item:u1", quantity = 1 },
					Regles,
					1000
				)
				remplir(data)
				local refus = { ok = false, reason = "coffre plein" }
				Guilde.settle(data, op.id, refus, "aureval", 4)
				expect(data.market).to.equal(nil)
				expect(data.guildOutbox.ops[op.id]).to.be.ok()
				data.items.plein1 = nil
				Guilde.settle(data, op.id, refus, "aureval", 4)
				expect(data.items.u1).to.be.ok()
				expect(data.guildOutbox.ops[op.id]).to.equal(nil)
			end
		)

		it(
			"une intention en attente ne part pas tant que le profil n'est pas sauvegardé",
			function()
				if game ~= nil then
					return
				end
				for _, flushOk in { false, true } do
					local data = profil()
					Guilde.begin(data, 1, { kind = "deposit", guild = "g", ecus = 5 }, Regles, 1000)
					local module, ecrits = service(data, flushOk)
					module.replayAll()
					expect(#ecrits).to.equal(if flushOk then 1 else 0)
				end
			end
		)
	end)
end
