--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local SfxData = Loader.load("data", "SfxData")
local ArmorData = Loader.load("data", "ArmorData")

return function()
	describe("SfxData.armorCue (capacités)", function()
		it("a un son pour chacune des 108 pièces, tous connus", function()
			for _, piece in ArmorData.pieces do
				local cue = SfxData.armorCue("skill_" .. piece.id)
				expect(cue ~= nil).to.equal(true)
				for _, part in cue do
					expect(SfxData.sounds[part.sound] ~= nil).to.equal(true)
				end
			end
		end)
	end)
end
