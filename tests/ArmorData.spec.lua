--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local ArmorData = Loader.load("data", "ArmorData")
local Skills = Loader.load("logic", "Skills")

return function()
	describe("ArmorData", function()
		it("compte 108 pièces : 3 matières x 3 emplacements x 12", function()
			expect(#ArmorData.pieces).to.equal(108)
			local count = {}
			for _, piece in ArmorData.pieces do
				local key = piece.material .. "/" .. piece.slot
				count[key] = (count[key] or 0) + 1
			end
			for _, material in ArmorData.materials do
				for _, slot in ArmorData.slots do
					expect(count[material .. "/" .. slot]).to.equal(12)
				end
			end
		end)

		it("donne à chaque pièce un nom et une capacité uniques", function()
			local names, skills, ids = {}, {}, {}
			for _, piece in ArmorData.pieces do
				expect(names[piece.name]).to.equal(nil)
				expect(skills[piece.skillName .. piece.slot .. piece.material]).to.equal(nil)
				expect(ids[piece.id]).to.equal(nil)
				names[piece.name .. piece.slot .. piece.material] = true
				skills[piece.skillName .. piece.slot .. piece.material] = true
				ids[piece.id] = true
			end
		end)

		it("produit des capacités valides pour le moteur de compétences", function()
			local skills = Skills.new(ArmorData.skillData)
			for _, piece in ArmorData.pieces do
				expect(skills.get(piece.skillId)).to.be.ok()
			end
		end)

		it(
			"n'a pas deux capacités aux chiffres identiques dans un même emplacement et une même matière",
			function()
				local seen = {}
				for _, def in ArmorData.skillData.classes.armure do
					local parts =
						{ def.shape.kind, tostring(def.multiplier), tostring(def.cooldown) }
					for _, effect in def.effects do
						table.insert(
							parts,
							effect.type
								.. tostring(effect.magnitude)
								.. tostring(effect.multiplier)
								.. tostring(effect.duration)
						)
					end
					local _key = string.sub(def.id, 1, #"armure.armure_tissu_casque_")
						.. table.concat(parts, "|")
					local group = string.match(def.id, "armure_%a+_%a+")
						.. "|"
						.. table.concat(parts, "|")
					expect(seen[group]).to.equal(nil)
					seen[group] = def.id
				end
			end
		)
	end)
end
