--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local IconSheets = Loader.load("logic", "IconSheets")
local ConsumableData = Loader.load("data", "ConsumableData")
local ConsumableIcons = Loader.load("data", "ConsumableIcons")

-- Identifiants des grillades, figés : ils sont dans les sauvegardes des joueurs.
local GRILLADES = string.split(
	"ardon arpe rochet ruite aumon erche nguille ardine areng aquereau hon orue ar orade ole "
		.. "aie sturgeon ilure anche amproie rabe omard revette oule uitre almar oulpe eduse lgue erle_d_huitre",
	" "
)

local function sheets(planches)
	return { taille = 256, planches = planches, index = { a = { 2, 256, 512 } } }
end

return function()
	describe("IconSheets", function()
		it("découpe l'icône d'une planche en ligne", function()
			local cut = IconSheets.find(sheets({ "rbxassetid://1", "rbxassetid://22" }), "a")
			expect(cut.image).to.equal("rbxassetid://22")
			expect(cut.x).to.equal(256)
			expect(cut.y).to.equal(512)
			expect(cut.size).to.equal(256)
		end)

		it("accepte une entrée à champs nommés", function()
			local data = { taille = 256, planches = { "rbxassetid://5" }, index = {} }
			data.index.b = { planche = 1, x = 768, y = 0 }
			expect(IconSheets.find(data, "b").x).to.equal(768)
		end)

		it("rend nil tant que l'image n'est pas en ligne", function()
			expect(IconSheets.find(sheets({}), "a")).never.to.be.ok()
			expect(IconSheets.find(sheets({ "rbxassetid://1" }), "a")).never.to.be.ok()
			expect(IconSheets.find(sheets({ "rbxassetid://1", "" }), "a")).never.to.be.ok()
			expect(IconSheets.find(sheets({ "rbxassetid://1", "rbxassetid://" }), "a")).never.to.be.ok()
			expect(IconSheets.find(sheets({ "rbxassetid://1", "rbxassetid://2" }), "inconnu")).never.to.be.ok()
		end)

		it("couvre chaque consommable du jeu", function()
			for _, consumable in ConsumableData.consumables do
				expect(ConsumableIcons.index[consumable.id]).to.be.ok()
			end
		end)
	end)

	describe("Grillades", function()
		it("gardent leurs 30 identifiants", function()
			for _, suffix in GRILLADES do
				expect(ConsumableData.names["plat_grille_" .. suffix]).to.be.ok()
			end
			local count = 0
			for id in ConsumableData.names do
				if string.find(id, "plat_grille_", 1, true) then
					count += 1
				end
			end
			expect(count).to.equal(30)
		end)

		it("accordent leur nom", function()
			expect(ConsumableData.names.plat_grille_arpe).to.equal("Carpe grillée")
			expect(ConsumableData.names.plat_grille_ardon).to.equal("Gardon grillé")
			expect(ConsumableData.names.plat_grille_erle_d_huitre).to.equal(
				"Perle d'huître grillée"
			)
		end)
	end)
end
