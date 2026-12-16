--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Moveset = Loader.load("logic", "combat/Moveset")
local AnimDef = Loader.load("logic", "combat/AnimDef")
local Categories = Loader.load("data", "combat/Categories")
local Bricks = Loader.load("data", "combat/Bricks")
local Balance = Loader.load("data", "combat/Balance")
local Ik = Loader.load("logic", "combat/Ik")
local Vec = Loader.load("logic", "combat/Vec")
local Rig = Loader.load("data", "combat/Rig")

-- Durées et instants d'impact du §16, dans l'ordre des coups.
local SPEC = {
	epees = { { 0.36, { 0.14 } }, { 0.36, { 0.13 } }, { 0.40, { 0.16 } }, { 0.62, { 0.30 } } },
	dagues = {
		{ 0.24, { 0.09 } },
		{ 0.24, { 0.09 } },
		{ 0.26, { 0.07, 0.15 } },
		{ 0.28, { 0.12 } },
		{ 0.48, { 0.18, 0.26 } },
	},
	lances = { { 0.40, { 0.16 } }, { 0.38, { 0.14 } }, { 0.44, { 0.20 } }, { 0.60, { 0.30 } } },
	haches = { { 0.52, { 0.24 } }, { 0.56, { 0.26 } }, { 0.80, { 0.42 } } },
	masses = { { 0.60, { 0.28 } }, { 0.62, { 0.30 } }, { 0.90, { 0.50 } } },
	fleaux = {
		{ 0.44, { 0.22 } },
		{ 0.46, { 0.24 } },
		{ 0.50, { 0.18, 0.36 } },
		{ 0.70, { 0.40 } },
	},
	arcs = { { 0.40, { 0.26 } }, { 0.36, { 0.23 } }, { 0.36, { 0.23 } }, { 0.70, { 0.52 } } },
	arbaletes = { { 0.34, { 0.10 } }, { 0.34, { 0.10 } }, { 0.50, { 0.10 } }, { 0.75, { 0.45 } } },
	batons_feu = { { 0.42, { 0.18 } }, { 0.42, { 0.18 } }, { 0.44, { 0.20 } }, { 0.85, { 0.50 } } },
}
SPEC.batons_givre = SPEC.batons_feu
SPEC.batons_lumiere = SPEC.batons_feu
SPEC.batons_damnes = SPEC.batons_feu

-- Sens de la main au passage de chaque impact (§16.2 à 16.7). "gauche" veut dire « vers la
-- gauche », "bas" « en descendant », "plat" « surtout horizontal ».
local PATHS = {
	epees = { { "gauche bas" }, { "droite bas" }, { "gauche plat" }, { "tour" } },
	dagues = { { "droite plat" }, { "gauche plat" }, { "estoc", "estoc" } },
	lances = { { "estoc" }, { "estoc" }, {}, { "estoc" } },
	haches = { { "gauche bas" }, { "droite plat" }, { "bas" } },
	masses = { { "gauche plat" }, { "droite haut" }, { "bas" } },
	fleaux = { {}, { "bas" }, {}, { "tour" } },
}

-- Pose de la main juste avant et juste après un impact, et rotation totale du bassin sur le coup.
local function around(moveset, step, at)
	local state = { hand = { 0, 0, 0 } }
	local before, after, strike
	local low, high = math.huge, -math.huge
	for _, key in step.keys do
		local pose = moveset.poses[key.pose]
		if pose.hand then
			state = { hand = pose.hand }
		end
		local yaw = pose.hips and pose.hips.yaw
		if yaw then
			low, high = math.min(low, yaw), math.max(high, yaw)
		end
		if key.t < at - 1e-6 then
			before = state
		elseif key.t > at + 1e-6 then
			after = after or state
		else
			strike = state
		end
	end
	return before, after, high - low, strike or after
end

local function problems(list)
	if #list > 0 then
		local shown = {}
		for i = 1, math.min(#list, 12) do
			shown[i] = list[i]
		end
		error(#list .. " problèmes :\n  " .. table.concat(shown, "\n  "), 0)
	end
end

local function poseDifference(a, b)
	local worst, where = 0, ""
	for name, joint in a.joints do
		local other = b.joints[name]
		if other then
			for i = 1, 3 do
				local delta = math.abs((joint.rot[i] - other.rot[i] + 180) % 360 - 180)
				if delta > worst then
					worst, where = delta, name
				end
			end
		end
	end
	return worst, where
end

-- Cinématique d'une animation, image par image (60 i/s).
local function frames(anim, visit)
	for i = 0, math.ceil(anim.duration * 60) do
		local t = math.min(i / 60, anim.duration)
		if anim.looped and t >= anim.duration then
			break
		end
		visit(Ik.solve(AnimDef.sample(anim, t)), t)
	end
end

-- Enfoncement de l'arme (prise exclue) dans la tête ou le buste, en studs.
local function bladeInside(set, anim)
	local halves = { Head = { 0.6, 0.6, 0.6 }, UpperTorso = { 1, 0.8, 0.5 } }
	local worst = 0
	frames(anim, function(f)
		local hand = f[set.weaponSide .. "Hand"]
		local ahead = Vec.apply(hand.rot, vector.create(0, 0, -1))
		for k = 0, 10 do
			local p = hand.pos + ahead * (0.6 + (set.weaponLength - 0.6) * k / 10)
			for part, half in halves do
				local l = Vec.invApply(f[part].rot, p - f[part].pos)
				local inside = math.min(
					half[1] - math.abs(l.x),
					half[2] - math.abs(l.y),
					half[3] - math.abs(l.z)
				)
				worst = math.max(worst, inside)
			end
		end
	end)
	return worst
end

-- Point le plus bas atteint par une cheville, par rapport à sa hauteur au sol.
local function lowestAnkle(anim)
	local low = math.huge
	frames(anim, function(f)
		for _, side in { "Right", "Left" } do
			local a = Rig.joints[side .. "Ankle"].a0
			local leg = f[side .. "LowerLeg"]
			local ankle = leg.pos + Vec.apply(leg.rot, vector.create(a[1], a[2], a[3]))
			low = math.min(low, ankle.y - Rig.floorY - Rig.ankleHeight)
		end
	end)
	return low
end

local function check(list, value, limit, label)
	if value > limit then
		table.insert(list, string.format("%s : %.2f", label, value))
	end
end

return function()
	describe("corps et arme", function()
		it("ne traverse ni la tête ni le buste avec les animations communes", function()
			local bad = {}
			for _, id in Categories.order do
				local set = Moveset.get(id)
				for name, anim in set.common do
					check(bad, bladeInside(set, anim), 0.3, id .. " " .. name)
				end
				for index, step in set.combo do
					check(bad, bladeInside(set, step.anim), 0.3, id .. " coup " .. index)
				end
			end
			problems(bad)
		end)

		it("sort la hache sans traverser la tête au début des capacités", function()
			local set = Moveset.get("haches")
			local bad = {}
			for _, name in Bricks.families.melee do
				local depth = bladeInside(set, Moveset.brick("haches", name).anim)
				check(bad, depth, 0.25, name)
			end
			problems(bad)
		end)

		it("garde les pieds sur le sol en reculant et en finissant à la lance", function()
			local bad = {}
			for _, id in Categories.order do
				local set = Moveset.get(id)
				check(bad, -lowestAnkle(set.common.knockback), 0.15, id .. " projection")
			end
			check(bad, -lowestAnkle(Moveset.get("lances").combo[4].anim), 0.15, "lances coup 4")
			problems(bad)
		end)

		it("roule sans passer la tête ni l'arme sous le sol", function()
			local bad = {}
			for _, id in Categories.order do
				local set = Moveset.get(id)
				frames(set.common.roll, function(f, t)
					local head = f.Head.pos.y - 0.6 - Rig.floorY
					if head < -0.35 then
						table.insert(bad, string.format("%s tête %.2f à %.2f", id, head, t))
					end
					-- Boule formée : l'arme est sur le côté, au-dessus du sol (arcs : autre forme).
					if set.family ~= "bow" and t >= 0.17 and t <= 0.33 then
						local hand = f[set.weaponSide .. "Hand"]
						local ahead = Vec.apply(hand.rot, vector.create(0, 0, -1))
						local tip = hand.pos.y + ahead.y * set.weaponLength - Rig.floorY
						if tip < -0.4 then
							table.insert(bad, string.format("%s arme %.2f à %.2f", id, tip, t))
						end
					end
				end)
			end
			problems(bad)
		end)

		it("frappe le sol avec le talon du bâton à l'attaque de zone (§16.10)", function()
			local set = Moveset.get("batons_feu")
			local zone = set.combo[4]
			local f = Ik.solve(AnimDef.sample(zone.anim, zone.hits[1].t))
			local hand = f.RightHand
			local ahead = Vec.apply(hand.rot, vector.create(0, 0, -1))
			-- Le talon dépasse de 1,2 stud derrière la main (LoadoutService).
			local heel = hand.pos.y - ahead.y * 1.2 - Rig.floorY
			expect(math.abs(heel) <= 0.35).to.equal(true)
		end)

		it("finit le dernier coup exactement dans la garde d'attente", function()
			local bad = {}
			for _, id in Categories.order do
				local set = Moveset.get(id)
				local last = set.combo[#set.combo].anim
				for name, joint in last.keyposes[#last.keyposes].joints do
					local first = set.common.idle.keyposes[1].joints[name]
					local a = Vec.euler(joint.rot[1], joint.rot[2], joint.rot[3])
					local b = Vec.euler(first.rot[1], first.rot[2], first.rot[3])
					check(bad, Vec.angle(Vec.relative(a, b)), 1, id .. " " .. name)
				end
			end
			problems(bad)
		end)

		it("allonge les fondus avec l'écart de pose, dans ses bornes", function()
			expect(AnimDef.blendTime(0, 0.05, 0.09)).to.equal(0.05)
			expect(AnimDef.blendTime(400, 0.12, 0.26)).to.equal(0.26)
			expect(AnimDef.blendTime(140, 0.12, 0.26)).to.be.near(0.2, 1e-6)
			expect(AnimDef.blendTime(10, 0.12, 0.09)).to.equal(0.12)
		end)

		it("fige plus longtemps sur les finishers, comme au §16", function()
			local stop = Balance.hitstop
			expect(stop.finishers.epees).to.equal(0.08)
			expect(stop.finishers.masses).to.equal(0.1)
			expect(stop.finisher > stop.hit).to.equal(true)
		end)
	end)

	describe("chorégraphies", function()
		it("reproduit les durées et impacts du document", function()
			local bad = {}
			for _, id in Categories.order do
				local set = Moveset.get(id)
				local expected = SPEC[id]
				if #set.combo ~= #expected then
					table.insert(
						bad,
						id .. " : " .. #set.combo .. " coups au lieu de " .. #expected
					)
					continue
				end
				for index, step in set.combo do
					if math.abs(step.duration - expected[index][1]) > 1e-6 then
						table.insert(bad, id .. " coup " .. index .. " : durée " .. step.duration)
					end
					for h, hit in step.hits do
						if math.abs(hit.t - (expected[index][2][h] or -1)) > 1e-6 then
							table.insert(bad, id .. " coup " .. index .. " : impact " .. hit.t)
						end
					end
				end
			end
			problems(bad)
		end)

		it("place chaque marqueur Hit à l'instant de l'impact, dans l'ordre", function()
			local bad = {}
			for _, id in Categories.order do
				local set = Moveset.get(id)
				for _, step in set.combo do
					local times = AnimDef.markerTimes(step.anim, "Hit")
					for index, hit in step.hits do
						if math.abs((times[index] or -1) - hit.t) > 1e-6 then
							table.insert(
								bad,
								step.anim.id .. " : marqueur Hit " .. index .. " décalé"
							)
						end
					end
					if step.cancelAt < 0 or step.cancelAt > step.duration then
						table.insert(bad, step.anim.id .. " : annulation hors de l'animation")
					end
				end
			end
			problems(bad)
		end)

		it("suit les trajectoires du document, coup par coup", function()
			local bad = {}
			for id, strikes in PATHS do
				local moveset = Categories.get(id).moveset
				for index, expected in strikes do
					local step = moveset.combo[index]
					for h, path in expected do
						local before, after, turned, strike = around(moveset, step, step.hits[h])
						-- Un estoc se lit de l'armé à l'impact ; une taille, de part et d'autre.
						if path == "estoc" then
							after = strike
						end
						local dx = after.hand[1] - before.hand[1]
						local dy = after.hand[2] - before.hand[2]
						local dz = after.hand[3] - before.hand[3]
						local ok = true
						if path == "tour" then
							ok = turned >= 300
						elseif path == "estoc" then
							ok = dz < -0.4
						else
							if string.find(path, "gauche") then
								ok = ok and dx < -0.4
							end
							if string.find(path, "droite") then
								ok = ok and dx > 0.4
							end
							if string.find(path, "bas") then
								ok = ok and dy < -0.2
							end
							if string.find(path, "haut") then
								ok = ok and dy > 0.2
							end
							if string.find(path, "plat") then
								ok = ok and math.abs(dy) <= math.abs(dx)
							end
						end
						if not ok then
							table.insert(
								bad,
								string.format(
									"%s coup %d impact %d : %s attendu, dx %.2f dy %.2f dz %.2f tour %.0f",
									id,
									index,
									h,
									path,
									dx,
									dy,
									dz,
									turned
								)
							)
						end
					end
				end
			end
			problems(bad)
		end)

		it("produit des animations valides, avec leurs marqueurs", function()
			local bad = {}
			for _, id in Categories.order do
				local set = Moveset.get(id)
				for index, step in set.combo do
					for _, message in AnimDef.validate(step.anim) do
						table.insert(bad, message)
					end
					if #AnimDef.markerTimes(step.anim, "Hit") ~= #step.hits then
						table.insert(bad, step.anim.id .. " : marqueurs Hit manquants")
					end
					if #AnimDef.markerTimes(step.anim, "CancelWindowOpen") ~= 1 then
						table.insert(bad, step.anim.id .. " : fenêtre d'annulation absente")
					end
					if index == #set.combo and not step.finisher then
						table.insert(bad, step.anim.id .. " : dernier coup sans finisher")
					end
				end
				for _, anim in set.common do
					for _, message in AnimDef.validate(anim) do
						table.insert(bad, message)
					end
				end
				for _, name in
					{
						"idle",
						"walk",
						"run",
						"draw",
						"sheath",
						"block",
						"roll",
						"dodge_front",
						"dodge_back",
						"dodge_left",
						"dodge_right",
						"hit_light",
						"hit_heavy",
						"knockback",
					}
				do
					if set.common[name] == nil then
						table.insert(bad, id .. " : animation commune absente " .. name)
					end
				end
			end
			problems(bad)
		end)

		it("place les mains et les pieds là où la chorégraphie les veut", function()
			local bad = {}
			for _, id in Categories.order do
				local set = Moveset.get(id)
				for _, step in set.combo do
					local report = Moveset.reports[step.anim.id]
					if
						report.handError > 0.45
						or report.offError > 0.55
						or report.footError > 0.1
					then
						table.insert(
							bad,
							string.format(
								"%s : main %.2f autre %.2f pieds %.2f",
								step.anim.id,
								report.handError,
								report.offError,
								report.footError
							)
						)
					end
				end
			end
			problems(bad)
		end)

		it("raccorde chaque coup au suivant sans saut de pose", function()
			local bad = {}
			for _, id in Categories.order do
				local set = Moveset.get(id)
				for index = 1, #set.combo - 1 do
					local a = set.combo[index].anim
					local b = set.combo[index + 1].anim
					local delta, joint = poseDifference(a.keyposes[#a.keyposes], b.keyposes[1])
					if delta > 25 then
						table.insert(
							bad,
							string.format("%s -> %d : %s %.0f°", a.id, index + 1, joint, delta)
						)
					end
				end
			end
			problems(bad)
		end)

		it("compile toutes les briques de chaque catégorie, aux bornes comprises", function()
			local bad = {}
			for _, id in Categories.order do
				local set = Moveset.get(id)
				local family = set.family
				for _, name in Bricks.families[family] do
					for _, bound in { 1, 2, 3 } do
						local params = {}
						for field, limits in Bricks.bounds[name] do
							params[field] = if type(limits) == "table"
								then limits[bound]
								else limits
						end
						local action = Moveset.brick(id, name, params)
						for _, message in AnimDef.validate(action.anim) do
							table.insert(bad, id .. " " .. message)
						end
						if #action.hits == 0 then
							table.insert(bad, id .. " " .. name .. " : aucun impact")
						end
					end
				end
			end
			problems(bad)
		end)

		it("n'a que des capacités construites sur des briques valides", function()
			local bad = {}
			for _, id in Categories.order do
				local category = Categories.get(id)
				if #category.skills ~= 2 then
					table.insert(bad, id .. " : " .. #category.skills .. " capacités")
				end
				for _, skill in category.skills do
					for _, step in skill.steps do
						for _, message in Bricks.validate(step.brick, step.params or {}) do
							table.insert(bad, id .. " " .. message)
						end
					end
				end
			end
			problems(bad)
		end)

		it("retombe sur les épées pour une catégorie inconnue", function()
			expect(Moveset.get("banane").category).to.equal("epees")
			expect(Moveset.get(nil).category).to.equal("epees")
		end)
	end)
end
