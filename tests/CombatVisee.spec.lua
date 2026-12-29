--!nocheck
-- Visée verrouillée au doigt : un appui verrouille puis change de cible, un appui long libère.
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Visee = Loader.load("logic", "combat/Visee")

local ORIGIN = { x = 0, z = 0 }
local FORWARD = { x = 0, z = -1 }

local function foe(id, x, z, overrides)
	local result = { id = id, x = x, z = z, hostile = true, alive = true, visible = true }
	for key, value in overrides or {} do
		result[key] = value
	end
	return result
end

return function()
	describe("Visee", function()
		it("verrouille, passe à la suivante, puis libère sur appui long", function()
			local state = Visee.new()
			local foes = { foe("centre", 0, -10), foe("droite", 8, -12) }
			expect(Visee.toucher(state, ORIGIN, FORWARD, foes, false)).to.equal("centre")
			expect(Visee.toucher(state, ORIGIN, FORWARD, foes, false)).to.equal("droite")
			expect(Visee.toucher(state, ORIGIN, FORWARD, foes, true)).to.equal(nil)
		end)

		it("passe à la cible suivante quand la cible meurt", function()
			local state = Visee.new()
			local foes = { foe("a", 0, -10), foe("b", 5, -15) }
			Visee.toucher(state, ORIGIN, FORWARD, foes, false)
			foes[1].alive = false
			expect(Visee.maj(state, ORIGIN, FORWARD, foes, 0.1)).to.equal("b")
		end)

		it("garde la cible derrière un obstacle un court instant seulement", function()
			local state = Visee.new()
			local foes = { foe("a", 0, -10) }
			Visee.toucher(state, ORIGIN, FORWARD, foes, false)
			foes[1].visible = false
			expect(Visee.maj(state, ORIGIN, FORWARD, foes, 1)).to.equal("a")
			expect(Visee.maj(state, ORIGIN, FORWARD, foes, 1)).to.equal(nil)
		end)

		it("lâche une cible trop loin et ne verrouille rien sans cible", function()
			local state = Visee.new()
			local foes = { foe("a", 0, -10) }
			Visee.toucher(state, ORIGIN, FORWARD, foes, false)
			foes[1].z = -200
			expect(Visee.maj(state, ORIGIN, FORWARD, foes, 0.1)).to.equal(nil)
			expect(Visee.toucher(state, ORIGIN, FORWARD, {}, false)).to.equal(nil)
		end)
	end)
end
