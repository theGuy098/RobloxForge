--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local WeaponAccess = Loader.load("logic", "WeaponAccess")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")

-- Boîtes (min, max) de vrais maillages, tirées de art/export/armes/*.glb.
local MODELS = {
	["FLE-01"] = {
		bois = { -0.15, -0.75, -0.15, 0.15, 1.33, 0.15 },
		cuir = { -0.2, -0.6, -0.19, 0.2, 0.55, 0.19 },
		metal = { -0.19, 1.15, -0.22, 1.59, 3.51, 0.22 },
		tranchant = { -0.23, -1.22, -0.48, 1.83, 3.65, 0.48 },
	},
	["ARC-01"] = {
		bois = { -0.85, -3.09, -0.16, 0.16, 3.09, 0.16 },
		cuir = { -0.92, -3.09, -0.21, 0.22, 3.09, 0.21 },
		tranchant = { -0.88, -3.35, -0.32, 0.1, 3.35, 0.37 },
	},
	["ARB-01"] = {
		bois = { -0.34, -1.55, -0.17, 0.5, 2.54, 0.35 },
		cuir = { -1.39, -0.32, -0.23, 1.39, 1.72, 0.44 },
		metal = { -1.37, -1.67, -0.17, 1.37, 2.63, 0.4 },
		tranchant = { -1.38, -1.64, -0.03, 1.38, 2.96, 0.39 },
	},
	["HAC-01"] = {
		bois = { -0.13, -0.9, -0.13, 0.13, 3.41, 0.13 },
		cuir = { -0.18, -0.55, -0.17, 0.18, 0.55, 0.17 },
		metal = { -0.55, -1.03, -0.2, 0.86, 3.36, 0.2 },
		tranchant = { -0.13, -1.31, -0.25, 1.18, 3.45, 0.25 },
	},
	["batons_feu_001"] = {
		bois = { -0.14, -2.6, -0.14, 0.14, 2.35, 0.14 },
		cuir = { -0.18, -2.3, -0.17, 0.18, 0.55, 0.17 },
		metal = { -0.78, -3, -0.78, 0.78, 3.15, 0.78 },
		lueur = { -0.4, 2.96, -0.31, 0.54, 4.16, 0.36 },
	},
}

-- `turned` : modèle importé avec un demi-tour autour de l'axe vertical (X et Z inversés).
local function pieces(name, turned)
	local flip = if turned then -1 else 1
	local list = {}
	for role, b in MODELS[name] do
		table.insert(list, {
			role = role,
			center = { flip * (b[1] + b[4]) / 2, (b[2] + b[5]) / 2, flip * (b[3] + b[6]) / 2 },
			half = { (b[4] - b[1]) / 2, (b[5] - b[2]) / 2, (b[6] - b[3]) / 2 },
		})
	end
	return list
end

local function allowed(overrides)
	local info = { isStudio = false, userId = 42, creatorType = "User", creatorId = 7 }
	for key, value in overrides do
		info[key] = value
	end
	return WeaponAccess.isAllowed(info)
end

return function()
	local function near(vector, x, y, z, tolerance)
		expect(math.abs(vector[1] - x) <= tolerance).to.equal(true)
		expect(math.abs(vector[2] - y) <= tolerance).to.equal(true)
		expect(math.abs(vector[3] - z) <= tolerance).to.equal(true)
	end

	describe("accès à l'arsenal", function()
		it("est ouvert à tous en Studio", function()
			expect(allowed({ isStudio = true })).to.equal(true)
		end)

		it("est réservé en ligne au créateur du jeu", function()
			expect(allowed({ userId = 7 })).to.equal(true)
			expect(allowed({})).to.equal(false)
			expect(allowed({ userId = 0, creatorId = 0 })).to.equal(false)
		end)

		it("est réservé au propriétaire quand un groupe détient le jeu", function()
			expect(allowed({ creatorType = "Group", groupOwnerId = 42 })).to.equal(true)
			expect(allowed({ creatorType = "Group", groupOwnerId = 43 })).to.equal(false)
			expect(allowed({ creatorType = "Group" })).to.equal(false)
			-- L'identifiant d'un groupe ne vaut pas identifiant de joueur.
			expect(allowed({ creatorType = "Group", userId = 7, groupOwnerId = 9 })).to.equal(false)
		end)
	end)

	describe("nom du modèle", function()
		it("suit le code de l'arme, sauf pour les armes de départ", function()
			expect(WeaponAccess.modelName("epe_14")).to.equal("EPE-14")
			expect(WeaponAccess.modelName("bda_26")).to.equal("BDA-26")
			expect(WeaponAccess.modelName("haches_001")).to.equal("haches_001")
			expect(WeaponAccess.modelName("batons_feu_001")).to.equal("batons_feu_001")
		end)

		it("donne un nom distinct à chacune des 324 armes et revient à l'identifiant", function()
			local seen, count = {}, 0
			for _, weapon in WeaponCatalog.weapons do
				local name = WeaponAccess.modelName(weapon.id)
				expect(seen[name]).to.equal(nil)
				expect(WeaponAccess.weaponId(name)).to.equal(weapon.id)
				seen[name] = true
				count += 1
			end
			expect(count).to.equal(324)
		end)
	end)

	describe("prise en main", function()
		for _, turned in { false, true } do
			local side = if turned then -1 else 1
			local label = if turned then " (import retourné)" else ""

			it("relève le repère d'import sur un fléau" .. label, function()
				local basis = WeaponAccess.reference(pieces("FLE-01", turned))
				near(basis.lateral, side, 0, 0, 0.01)
				near(basis.long, 0, 1, 0, 0.01)
			end)

			it("tient hache et fléau par le manche, tête du bon côté" .. label, function()
				local axe = WeaponAccess.hold("haches", pieces("HAC-01", turned))
				near(axe.forward, 0, 1, 0, 0.01)
				near(axe.up, side, 0, 0, 0.01)
				near(axe.anchor, 0, 0, 0, 0.1)
				local flail = WeaponAccess.hold("fleaux", pieces("FLE-01", turned))
				near(flail.up, -side, 0, 0, 0.01)
				near(flail.anchor, 0, 0, 0, 0.1)
			end)

			it("tient l'arc debout, ventre devant" .. label, function()
				local basis = WeaponAccess.reference(pieces("FLE-01", turned))
				local bow = WeaponAccess.hold("arcs", pieces("ARC-01", turned), basis)
				near(bow.forward, side, 0, 0, 0.01)
				near(bow.up, 0, 1, 0, 0.01)
				near(bow.anchor, 0, 0, 0, 0.1)
			end)

			it("tient l'arbalète à plat, détente au point de prise" .. label, function()
				local basis = WeaponAccess.reference(pieces("FLE-01", turned))
				local crossbow = WeaponAccess.hold("arbaletes", pieces("ARB-01", turned), basis)
				near(crossbow.forward, 0, 1, 0, 0.01)
				near(crossbow.up, 0, 0, side, 0.01)
				near(crossbow.anchor, 0, 0, 0, 0.15)
			end)

			it("tient le bâton par sa poignée, pointe devant" .. label, function()
				local staff = WeaponAccess.hold("batons_feu", pieces("batons_feu_001", turned))
				near(staff.forward, 0, 1, 0, 0.01)
				near(staff.anchor, 0, -0.2, 0, 0.1)
			end)
		end
	end)

	describe("arme rangée dans le dos", function()
		local limits = { plane = 1, yMin = -3, yMax = 4, midY = 0.5, midX = 0.25 }
		local function box(x0, y0, z0, x1, y1, z1)
			local list = {}
			for _, x in { x0, x1 } do
				for _, y in { y0, y1 } do
					for _, z in { z0, z1 } do
						table.insert(list, { x, y, z })
					end
				end
			end
			return list
		end
		local function bounds(corners, shift)
			local low, high =
				{ math.huge, math.huge, math.huge }, { -math.huge, -math.huge, -math.huge }
			for _, c in corners do
				for axis = 1, 3 do
					low[axis] = math.min(low[axis], c[axis] + shift[axis])
					high[axis] = math.max(high[axis], c[axis] + shift[axis])
				end
			end
			return low, high
		end

		it("colle l'arme derrière le plan arrière, jamais dedans", function()
			-- Arme dont la prise est très décalée : une pose fixe la ferait traverser le dos.
			local corners = box(-0.2, -1, -0.8, 0.2, 5, 0.3)
			local low = bounds(corners, WeaponAccess.backShift(corners, limits))
			expect(math.abs(low[3] - limits.plane) < 1e-9).to.equal(true)
		end)

		it("centre l'arme en X et en hauteur quand elle tient", function()
			local corners = box(-0.4, -1, 0, 0.4, 2, 0.2)
			local shift = WeaponAccess.backShift(corners, limits)
			local low, high = bounds(corners, shift)
			expect(math.abs((low[1] + high[1]) / 2 - limits.midX) < 1e-9).to.equal(true)
			expect(math.abs((low[2] + high[2]) / 2 - limits.midY) < 1e-9).to.equal(true)
		end)

		it("remonte une arme qui descendrait sous la cheville", function()
			local corners = box(-0.1, -2, 0, 0.1, 5, 0.2) -- 7 de haut, centre voulu 0.5 : bas à -3 pile
			local low, high = bounds(corners, WeaponAccess.backShift(corners, limits))
			expect(low[2] >= limits.yMin - 1e-9).to.equal(true)
			expect(high[2] <= limits.yMax + 1e-9).to.equal(true)
			local tall = box(-0.1, 0, 0, 0.1, 10, 0.2) -- plus longue que la plage : dépasse des deux bouts
			local tallLow, tallHigh = bounds(tall, WeaponAccess.backShift(tall, limits))
			expect(math.abs((limits.yMin - tallLow[2]) - (tallHigh[2] - limits.yMax)) < 1e-9).to.equal(
				true
			)
		end)

		it(
			"range les modèles de référence derrière le plan, dans la plage quand ils y tiennent",
			function()
				for _, weapon in WeaponCatalog.weapons do
					local key = WeaponAccess.modelName(weapon.id)
					local model = MODELS[key]
					if model then
						local corners = {}
						for _, b in model do
							for _, c in box(b[1], b[2], b[3], b[4], b[5], b[6]) do
								table.insert(corners, c)
							end
						end
						local shift = WeaponAccess.backShift(corners, limits)
						local low, high = bounds(corners, shift)
						expect(low[3] >= limits.plane - 1e-9).to.equal(true)
						if high[2] - low[2] <= limits.yMax - limits.yMin then
							expect(low[2] >= limits.yMin - 1e-9).to.equal(true)
							expect(high[2] <= limits.yMax + 1e-9).to.equal(true)
						end
					end
				end
			end
		)
	end)
end
