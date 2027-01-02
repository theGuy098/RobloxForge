--!nocheck
-- Revue anti-triche (docs/reprise/branchement/revue_abus.md) : un essai d'abus par faille corrigée, et le contrôle
-- des remotes des services récents.
return function()
	if game ~= nil then
		return
	end
	local Boutique = require("../src/shared/logic/BoutiqueLouee")
	local PlayerDefaults = require("../src/shared/data/PlayerDefaults")
	local DataSchema = require("../src/shared/logic/DataSchema")
	local Validators = require("../src/shared/logic/Validators")
	local fs = require("@lune/fs")

	local NOW = 1830000000

	local function copy(value)
		if type(value) ~= "table" then
			return value
		end
		local out = {}
		for k, v in value do
			out[k] = copy(v)
		end
		return out
	end

	describe("Revue anti-triche", function()
		-- Un envoi resté en attente repart avant la nouvelle demande et suspend le fil : le joueur en profite pour
		-- proposer tous ses écus et son fer dans un échange.
		it(
			"boutique : un échange ouvert pendant un envoi en attente gèle bien les biens",
			function()
				local docs, down = {}, false
				local trade = { open = false }
				local data = DataSchema.new(PlayerDefaults).default(NOW)
				data.ecus = 1000000
				data.materials = { fer_brut = 100 }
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
						trade.open = true
						docs[town] = transform(copy(docs[town]))
						return true
					end,
					gel = function(request)
						request.frozenEcus = if trade.open then data.ecus else 0
						request.frozenQuantity = if trade.open and request.kind == "stock"
							then 100
							else 0
					end,
				}
				local function act(kind, fields)
					local request = copy(fields or {})
					request.kind, request.town, request.stall = kind, "val_daube", "e4"
					return Boutique.execute(port, "7", request, 10)
				end
				expect(act("rent", { name = "Chez moi" })).to.equal(true)
				for _, essai in
					{
						{ "pay", {}, "not_enough_ecus" },
						{
							"stock",
							{ itemKey = "material:fer_brut", quantity = 10, unitPrice = 5 },
							"in_trade",
						},
					}
				do
					down = true
					trade.open = false
					act("rename", { name = "Encore moi" })
					down, trade.open = false, false
					local ecus, fer = data.ecus, data.materials.fer_brut
					local ok, reason = act(essai[1], essai[2])
					expect(ok).to.equal(false)
					expect(reason).to.equal(essai[3])
					expect(data.ecus).to.equal(ecus)
					expect(data.materials.fer_brut).to.equal(fer)
				end
			end
		)

		it(
			"boutique : le service relit le gel au moment d'engager, pas avant les attentes",
			function()
				local source = fs.readFile("src/server/services/BoutiqueLoueeService.lua")
				local gel = string.find(source, "gel = function(request", 1, true)
				expect(gel).to.be.ok()
				local _, reads = string.gsub(source, "TradeGel%.frozen", "")
				expect(reads).to.equal(2)
			end
		)

		it("remotes récents : chacun a ses types et sa limite de fréquence", function()
			local modules = {
				"Eveil",
				"ChefsOeuvre",
				"Hospice",
				"Chroniques",
				"MarcheInfos",
				"FactionsVilles",
				"Etage",
				"Chambre",
				"Encheres",
				"ContratsJoueurs",
				"Boutiques",
				"ReserveGravure",
				"Carnet",
				"Voyage",
				"Courrier",
			}
			for _, name in modules do
				local build = (require :: any)("../src/shared/data/remotes/" .. name)
				for _, definition in build(Validators) do
					if definition.kind ~= "serverEvent" then
						local what = name .. "." .. definition.name
						assert(type(definition.args) == "table", what .. " sans types")
						local rate = definition.rate
						assert(
							rate
								and rate.capacity >= 1
								and rate.capacity <= 10
								and rate.refill > 0
								and rate.refill <= 5,
							what .. " sans limite raisonnable"
						)
					end
				end
			end
		end)
	end)
end
