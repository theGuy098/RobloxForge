--!nocheck
-- Gestes de métier et regard des PNJ au repos.
local Gestures = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.logic.npc.Gestures)
	else require("../src/shared/logic/npc/Gestures")

local Marche = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.logic.npc.Marche)
	else require("../src/shared/logic/npc/Marche")
local NpcMarcheData = if game ~= nil
	then require(game:GetService("ReplicatedStorage").Shared.data.NpcMarcheData)
	else require("../src/shared/data/NpcMarcheData")

local function fresh()
	return {
		shoulderR = 0,
		shoulderL = 0,
		elbowR = 0,
		elbowL = 0,
		armOutR = 0,
		torsoLean = 0,
		headPitch = 0,
	}
end

return function()
	describe("gestes de métier", function()
		it("le forgeron lève puis abat le marteau", function()
			local low, high = math.huge, -math.huge
			for step = 0, 99 do
				local pose = fresh()
				Gestures.apply("forgeron", step * 0.015, pose, 1)
				low = math.min(low, pose.shoulderR)
				high = math.max(high, pose.shoulderR)
			end
			expect(high - low > 50).to.equal(true)
		end)

		it("un métier sans geste ne change pas la pose", function()
			local pose = fresh()
			Gestures.apply("garde", 3.2, pose, 1)
			expect(pose.shoulderR).to.equal(0)
			expect(pose.elbowR).to.equal(0)
		end)

		it("l'intensité nulle (en marche) n'ajoute rien", function()
			local pose = fresh()
			Gestures.apply("forgeron", 0.4, pose, 0)
			expect(pose.shoulderR).to.equal(0)
		end)

		it("le marchand ne présente que pendant sa fenêtre", function()
			local early, late = fresh(), fresh()
			Gestures.apply("epicier", 1.2, early, 1)
			Gestures.apply("epicier", 6, late, 1)
			expect(early.shoulderR > 10).to.equal(true)
			expect(late.shoulderR).to.equal(0)
		end)

		it("la jupe longue réduit hanche, genou et cheville et raccourcit la foulée", function()
			local skirt = NpcMarcheData.longSkirt
			expect(skirt.swing > 0 and skirt.swing < 1).to.equal(true)
			expect(skirt.stride > 0 and skirt.stride <= 1).to.equal(true)
			local pose =
				Marche.walkPose(NpcMarcheData, 0.1, Marche.variation("jupe", NpcMarcheData))
			local before = table.clone(pose)
			Marche.limitLegs(pose, skirt.swing)
			for _, key in { "hipL", "hipR", "kneeL", "kneeR", "ankleL", "ankleR" } do
				expect(math.abs(pose[key] - before[key] * skirt.swing) < 1e-9).to.equal(true)
			end
			-- Le reste du corps (bras, buste) ne bouge pas.
			expect(pose.shoulderL).to.equal(before.shoulderL)
			expect(pose.torsoYaw).to.equal(before.torsoYaw)
		end)

		it("chaque métier à geste a une famille connue", function()
			for _, trade in { "forgeron", "scribe", "boulanger", "pecheur", "epicier" } do
				expect(Gestures.family(trade) ~= nil).to.equal(true)
			end
			expect(Gestures.family("garde")).to.equal(nil)
		end)
	end)

	describe("regard vers le joueur", function()
		it("un joueur devant est regardé droit", function()
			-- Corps tourné vers -Z (yaw 0), joueur à 6 studs devant.
			local yaw = Gestures.gazeTarget(0, -6, 0)
			expect(yaw ~= nil and math.abs(yaw) < 1e-6).to.equal(true)
		end)

		it(
			"un joueur à gauche donne un écart de signe opposé à celui d'un joueur à droite",
			function()
				local left = Gestures.gazeTarget(-4, -4, 0)
				local right = Gestures.gazeTarget(4, -4, 0)
				expect(left ~= nil and right ~= nil).to.equal(true)
				expect(left * right < 0).to.equal(true)
				expect(math.abs(left) <= Gestures.gaze.maxYaw).to.equal(true)
			end
		)

		it("hors de portée ou dans le dos, pas de regard", function()
			expect(Gestures.gazeTarget(0, -40, 0)).to.equal(nil)
			expect(Gestures.gazeTarget(0, 6, 0)).to.equal(nil)
		end)
	end)
end
