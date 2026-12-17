--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ArmorPoses = Loader.load("logic", "combat/ArmorPoses")
local Rig = Loader.load("data", "combat/Rig")
local ArmorData = Loader.load("data", "ArmorData")

return function()
	describe("ArmorPoses", function()
		it(
			"construit chaque posture avec des poses triées et des articulations connues",
			function()
				for _, name in ArmorPoses.names do
					local def = ArmorPoses.build(name, 0.5, 0.6)
					expect(def ~= nil).to.equal(true)
					local previous = -1
					for _, pose in def.keyposes do
						expect(pose.t > previous).to.equal(true)
						expect(pose.t <= def.duration + 1e-6).to.equal(true)
						previous = pose.t
						for joint in pose.joints do
							expect(Rig.joints[joint] ~= nil).to.equal(true)
						end
					end
				end
			end
		)

		it("couvre toutes les postures utilisées par les compétences d'armure", function()
			for _, def in ArmorData.skillData.classes.armure do
				expect(ArmorPoses.build(def.animation.pose, 0.5, 0.5) ~= nil).to.equal(true)
			end
		end)

		it("ignore une posture inconnue", function()
			expect(ArmorPoses.build("inconnue", 0.5, 0.5)).to.equal(nil)
		end)
	end)
end
