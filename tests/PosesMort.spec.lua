--!nocheck
local Poses
if game ~= nil then
	Poses =
		require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").logic.monstres.Poses)
else
	Poses = require("../src/shared/logic/monstres/Poses")
end

local PARAMS = { amplitude = 1, posture = 0, phase = 0 }

return function()
	describe("mort des corps larges et bas", function()
		it("le crabe se retourne sur le dos et finit au sol, pas sur la tranche", function()
			for _, morphotype in { "Crustace", "Hexapode", "Octopode" } do
				local fin = Poses.compute(morphotype, "mort", 3, PARAMS)
				-- Demi-tour complet : pi, pas 1,35 rad (la tranche, qui plongeait de 2,6 studs).
				expect(fin.Racine.rx).to.be.near(math.pi, 0.001)
				-- Relevé de toute la hauteur moins le tassement : le dos touche le sol.
				expect(fin.Racine.y).to.be.near(0.97, 0.001)
			end
		end)

		it("ne passe jamais sous le sol pendant le retournement", function()
			-- Corps de 2,2 de haut, 3,5 de profondeur : le point le plus bas pendant le demi-tour.
			local hauteur, profondeur = 2.2, 3.5
			for i = 0, 40 do
				local pose = Poses.compute("Crustace", "mort", i * 0.05, PARAMS)
				local a, y = pose.Racine.rx, pose.Racine.y * hauteur
				local bas = math.min(
					y - profondeur / 2 * math.sin(a),
					y + hauteur * math.cos(a) - profondeur / 2 * math.sin(a),
					y + profondeur / 2 * math.sin(a)
				)
				expect(bas >= -0.1).to.equal(true)
			end
		end)

		it("les autres morphotypes gardent leur mort", function()
			local pose = Poses.compute("Quadrupede", "mort", 1.4, PARAMS)
			expect(math.abs(pose.Racine.rz or 0) > 0.5).to.equal(true)
		end)
	end)
end
