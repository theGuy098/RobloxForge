--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ArmorModelLoader = Loader.load("logic", "ArmorModelLoader")
local ArmorModelIds = Loader.load("data", "ArmorModelIds")
local ArmorData = Loader.load("data", "ArmorData")

-- Identifiants de art/armor/model_ids.json, lus sous Lune seulement (dans Studio, le fichier n'existe pas).
local function idsDuJson(): { [string]: string }?
	if game ~= nil then
		return nil
	end
	local fs = (require :: any)("@lune/fs")
	local serde = (require :: any)("@lune/serde")
	return serde.decode("json", fs.readFile("art/armor/model_ids.json"))
end

local function compte(table_: { [string]: any }): number
	local n = 0
	for _ in table_ do
		n += 1
	end
	return n
end

return function()
	describe("Chargement des maillages d'armure", function()
		it("liste les identifiants triés, un par asset généré", function()
			local ids = ArmorModelLoader.ids()
			expect(#ids).to.equal(compte(ArmorModelIds))
			for i = 2, #ids do
				expect(ids[i - 1] < ids[i]).to.equal(true)
			end
		end)

		it("correspond exactement à art/armor/model_ids.json (Lune)", function()
			local json = idsDuJson()
			if json == nil then
				return
			end
			expect(compte(ArmorModelIds)).to.equal(compte(json))
			for id, url in json do
				expect(ArmorModelIds[id]).to.equal(tonumber(string.sub(url, #"rbxassetid://" + 1)))
				expect(ArmorModelLoader.assetUrl(id)).to.equal(url)
			end
		end)

		it("renvoie nil pour une pièce sans asset", function()
			expect(ArmorModelLoader.assetId("armure_inconnue_casque_01")).to.equal(nil)
			expect(ArmorModelLoader.assetUrl("armure_inconnue_casque_01")).to.equal(nil)
		end)

		it("plan ignore les pièces dont le patron existe déjà et garde l'ordre", function()
			local ids =
				{ "armure_cuir_bottes_01", "armure_cuir_bottes_02", "armure_cuir_bottes_03" }
			local aCharger = ArmorModelLoader.plan({ armure_cuir_bottes_02 = true }, ids)
			expect(#aCharger).to.equal(2)
			expect(aCharger[1]).to.equal("armure_cuir_bottes_01")
			expect(aCharger[2]).to.equal("armure_cuir_bottes_03")
		end)

		it("plan renvoie tout quand rien n'existe encore", function()
			local ids = { "armure_tissu_casque_01", "armure_tissu_casque_02" }
			expect(#ArmorModelLoader.plan({}, ids)).to.equal(2)
		end)

		it("isValidTemplate accepte un MeshPart valide parmi d'autres noms", function()
			local id = "armure_plaque_plastron_07"
			expect(ArmorModelLoader.isValidTemplate({ id .. "__UpperTorso__main" }, id)).to.equal(
				true
			)
			expect(ArmorModelLoader.isValidTemplate({ "Bidule", id .. "__Head__trim" }, id)).to.equal(
				true
			)
		end)

		it(
			"isValidTemplate refuse une liste vide, un nom d'une autre pièce ou un nom mal formé",
			function()
				local id = "armure_plaque_plastron_07"
				expect(ArmorModelLoader.isValidTemplate({}, id)).to.equal(false)
				expect(ArmorModelLoader.isValidTemplate({ "Mesh", "MeshPart" }, id)).to.equal(false)
				expect(
					ArmorModelLoader.isValidTemplate({ "armure_tissu_casque_01__Head__main" }, id)
				).to.equal(false)
				expect(ArmorModelLoader.isValidTemplate({ id .. "__Hips__main" }, id)).to.equal(
					false
				)
			end
		)

		it("chaque identifiant suit le format des pièces ou existe dans ArmorData", function()
			local motif = "^armure_(%a+)_(%a+)_(%d%d)$"
			local materiaux, emplacements = {}, {}
			for _, m in ArmorData.materials do
				materiaux[m] = true
			end
			for _, s in ArmorData.slots do
				emplacements[s] = true
			end
			for _, id in ArmorModelLoader.ids() do
				local materiau, emplacement = string.match(id, motif)
				local conforme = materiau ~= nil
					and materiaux[materiau] == true
					and emplacements[emplacement] == true
				local connu = ArmorData.byId[id] ~= nil
				expect(conforme or connu).to.equal(true)
				expect(ArmorModelIds[id] > 0).to.equal(true)
			end
		end)
	end)
end
