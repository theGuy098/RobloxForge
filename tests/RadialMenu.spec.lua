--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local RadialMenu = Loader.load("logic", "RadialMenu")
local HudLayout = Loader.load("logic", "HudLayout")

local function overlap(a, b)
	return a[1] < b[3] and b[1] < a[3] and a[2] < b[4] and b[2] < a[4]
end
local function buttonRect(layout, slot)
	local half = layout.button / 2
	return { slot.x - half, slot.y - half, slot.x + half, slot.y + half }
end

-- Téléphones de référence de HudLayout, et les deux tailles des captures.
local function phones()
	local list = {
		{ name = "844x390", w = 844, h = 390 - 58 },
		{ name = "740x360", w = 740, h = 360 - 58 },
	}
	for _, screen in HudLayout.screens do
		local area = HudLayout.areaOf(screen, "core")
		table.insert(list, { name = screen.name, w = area.x1 - area.x0, h = area.y1 - area.y0 })
	end
	return list
end

return function()
	describe("menu en rond", function()
		local function check(name, layout, w, h)
			local rects = {}
			for index, slot in layout.slots do
				local button = buttonRect(layout, slot)
				local label = { RadialMenu.labelRect(layout, slot) }
				for _, rect in { button, label } do
					local inside = rect[1] >= 0 and rect[2] >= 0 and rect[3] <= w and rect[4] <= h
					expect(`{name} {index} dedans {inside}`).to.equal(`{name} {index} dedans true`)
				end
				table.insert(rects, { index = index, button = button, label = label })
			end
			for i, a in rects do
				for j, b in rects do
					if i < j then
						expect(`{name} {i}/{j} {overlap(a.button, b.button)}`).to.equal(
							`{name} {i}/{j} false`
						)
						expect(`{name} noms {i}/{j} {overlap(a.label, b.label)}`).to.equal(
							`{name} noms {i}/{j} false`
						)
					end
					if i ~= j then
						expect(`{name} nom {i} sur {j} {overlap(a.label, b.button)}`).to.equal(
							`{name} nom {i} sur {j} false`
						)
					end
				end
			end
		end

		it("tient sur tous les téléphones de référence, de 3 à 8 boutons", function()
			for _, phone in phones() do
				for count = 3, 8 do
					local layout = RadialMenu.layout(count, phone.w, phone.h, true)
					expect(layout.button >= RadialMenu.MIN_TARGET).to.equal(true)
					expect(#layout.slots).to.equal(count)
					check(`{phone.name} x{count}`, layout, phone.w, phone.h)
				end
			end
		end)

		it("reste sous le pouce droit, sans passer sous 44 px, jusqu'à 11 boutons", function()
			for _, phone in phones() do
				for count = 1, 11 do
					local layout = RadialMenu.layout(count, phone.w, phone.h, true)
					expect(layout.button >= RadialMenu.MIN_TARGET).to.equal(true)
					for index, slot in layout.slots do
						-- Le pouce pivote près du coin bas droit.
						local reach = math.sqrt((phone.w - slot.x) ^ 2 + (phone.h - slot.y) ^ 2)
						expect(`{phone.name} {count}/{index} {reach <= RadialMenu.THUMB_REACH}`).to.equal(
							`{phone.name} {count}/{index} true`
						)
						expect(slot.y - layout.button / 2 >= 0).to.equal(true)
						expect(slot.y + layout.button / 2 <= phone.h).to.equal(true)
					end
				end
			end
		end)

		it("s'ouvre autour de la main sur ordinateur, sans sortir de l'écran", function()
			local layout = RadialMenu.layout(9, 1408, 860, false, 700, 430)
			expect(layout.cx).to.equal(700)
			expect(layout.cy).to.equal(430)
			check("ordinateur", layout, 1408, 860)
			-- Main au bord : le rond se décale juste ce qu'il faut.
			check("bord", RadialMenu.layout(9, 1408, 860, false, 20, 850), 1408, 860)
		end)

		it("équilibre les deux côtés et ouvre du premier au dernier", function()
			local layout = RadialMenu.layout(8, 844, 332, true)
			local left = 0
			for _, slot in layout.slots do
				left += if slot.side < 0 then 1 else 0
			end
			expect(left).to.equal(4)
			expect(RadialMenu.delay(1, 8, 0.2)).to.equal(0)
			expect(RadialMenu.delay(8, 8, 0.2)).to.equal(0.2)
			expect(RadialMenu.delay(1, 1, 0.2)).to.equal(0)
		end)
	end)
end
