--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local NpcLook = Loader.load("logic", "NpcLook")
local NpcData = Loader.load("data", "NpcData")

local looks = {}
for _, npc in NpcData.npcs do
	looks[npc.id] = NpcLook.describe(npc)
end

local function signature(look)
	local pieces = { look.trade, look.hairStyle, look.beard, look.headwear, look.garment }
	for _, part in look.parts do
		table.insert(pieces, part.shape .. table.concat(part.color, ","))
	end
	for _, color in { look.skin, look.hair, look.cloth } do
		table.insert(pieces, table.concat(color, ","))
	end
	return table.concat(pieces, "|")
end

return function()
	describe("apparence des PNJ", function()
		it("est déterministe", function()
			for i = 1, #NpcData.npcs, 37 do
				local npc = NpcData.npcs[i]
				expect(signature(NpcLook.describe(npc))).to.equal(signature(looks[npc.id]))
			end
		end)

		it(
			"aucune coiffure, barbe ni couvre-chef ne recouvre les yeux, le nez ou la bouche",
			function()
				-- Points du visage en studs, dans le repère de la tête : yeux, sourcils, nez, bouche, pour l'écart
				-- minimal et maximal des yeux (addFace : 0,9 à 1,1).
				local points = {
					{ 0, -0.07, -0.59 },
					{ 0, -0.28, -0.565 },
				}
				for _, gap in { 0.9, 1.1 } do
					for _, side in { -1, 1 } do
						table.insert(points, { side * 0.21 * gap, 0.08, -0.555 })
						table.insert(points, { side * 0.215 * gap, 0.215, -0.575 })
					end
				end
				local function covers(part, point)
					local dx = (point[1] - part.pos[1]) / (part.size[1] / 2)
					local dy = (point[2] - part.pos[2]) / (part.size[2] / 2)
					local dz = (point[3] - part.pos[3]) / (part.size[3] / 2)
					if part.shape == "ball" then
						return dx * dx + dy * dy + dz * dz < 1
					end
					return math.abs(dx) < 1 and math.abs(dy) < 1 and math.abs(dz) < 1
				end
				local faults = {}
				for id, look in looks do
					-- Les lunettes sont posées devant les yeux exprès.
					if not table.find(look.extras, "lunettes") then
						for index = NpcLook.facePartCount + 1, #look.parts do
							local part = look.parts[index]
							if part.limb == "Head" then
								for _, point in points do
									if covers(part, point) then
										table.insert(
											faults,
											id .. " " .. look.hairStyle .. "/" .. look.headwear
										)
									end
								end
							end
						end
					end
				end
				expect(table.concat(faults, ", ")).to.equal("")
			end
		)

		it("reste sous le plafond de pièces, sur des membres connus", function()
			local shapes = { block = true, wedge = true, ball = true, post = true }
			for _, look in looks do
				expect(#look.parts <= NpcLook.maxParts).to.equal(true)
				expect(#look.parts >= 15).to.equal(true)
				for _, part in look.parts do
					expect(NpcLook.reference[part.limb]).to.be.ok()
					expect(shapes[part.shape]).to.equal(true)
					for i = 1, 3 do
						expect(part.size[i] > 0).to.equal(true)
						expect(part.color[i] >= 0 and part.color[i] <= 255).to.equal(true)
					end
				end
			end
		end)

		it("colore chaque membre", function()
			for _, look in looks do
				for limb in NpcLook.reference do
					expect(look.limbs[limb]).to.be.ok()
				end
			end
		end)

		it("reconnaît le métier de chaque PNJ", function()
			for _, npc in NpcData.npcs do
				expect(looks[npc.id].trade ~= "habitant").to.equal(true)
			end
		end)

		it("donne à chaque métier un objet en main ou sur le dos", function()
			for _, look in looks do
				local held = false
				for _, part in look.parts do
					if
						part.limb == "RightHand"
						or part.limb == "LeftHand"
						or (part.limb == "UpperTorso" and part.pos[3] >= 0.7)
						or look.trade == "couturier"
					then
						held = true
						break
					end
				end
				expect(held).to.equal(true)
			end
		end)

		it("arme et casque les gardes", function()
			local guards = 0
			for _, look in looks do
				if look.trade == "garde" then
					guards += 1
					expect(look.headwear).to.equal("casque")
					expect(look.garment).to.equal("armure")
				end
			end
			expect(guards > 0).to.equal(true)
		end)

		it("pas de barbe sur les femmes", function()
			for _, look in looks do
				if look.female then
					expect(look.beard).to.equal("aucune")
				end
			end
		end)

		it("offre une grande variété", function()
			local seen, total, distinct = {}, 0, 0
			local styles = { hairStyle = {}, beard = {}, headwear = {} }
			for _, look in looks do
				total += 1
				local key = signature(look)
				if not seen[key] then
					seen[key] = true
					distinct += 1
				end
				for field, values in styles do
					values[look[field]] = true
				end
			end
			expect(distinct >= total * 0.98).to.equal(true)
			local function count(values)
				local n = 0
				for _ in values do
					n += 1
				end
				return n
			end
			expect(count(styles.hairStyle) >= 8).to.equal(true)
			expect(count(styles.beard) >= 6).to.equal(true)
			expect(count(styles.headwear) >= 8).to.equal(true)
		end)
	end)
end
