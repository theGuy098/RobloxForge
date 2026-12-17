--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local DataSchema = Loader.load("logic", "DataSchema")
local PlayerDefaults = Loader.load("data", "PlayerDefaults")
local VfxRules = Loader.load("logic", "VfxRules")
local ArmorData = Loader.load("data", "ArmorData")
local ArmorLooks = Loader.load("data", "ArmorLooks")

local schema = DataSchema.new(PlayerDefaults)

return function()
	describe("Équipement d'armure", function()
		it("accepte un profil avec armures portées et refuse un profil mal formé", function()
			local data = schema.default(1000)
			data.equipment = { casque = "abc", bottes = "def" }
			expect(schema.validate(data)).to.equal(true)
			data.equipment = { casque = 12 }
			expect(schema.validate(data)).to.equal(false)
			data.equipment = "x"
			expect(schema.validate(data)).to.equal(false)
		end)

		it("déduit le type d'armure de la matière de la pièce portée", function()
			local kind, rarity = VfxRules.pickArmor({
				a = { defId = "armure_plaque_casque_01", rarity = "rare", power = 5 },
			})
			expect(kind).to.equal("lourd")
			expect(rarity).to.equal("rare")
			local none = VfxRules.pickArmor({})
			expect(none).to.equal(nil)
		end)

		it("a un aspect 3D pour chacune des 108 pièces", function()
			for _, piece in ArmorData.pieces do
				local looks = ArmorLooks[piece.id]
				expect(looks ~= nil and #looks > 0).to.equal(true)
			end
		end)
	end)
end
