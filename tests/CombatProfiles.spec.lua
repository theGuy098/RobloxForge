--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Profiles = Loader.load("logic", "combat/Profiles")
local Moveset = Loader.load("logic", "combat/Moveset")
local Hitbox = Loader.load("logic", "combat/Hitbox")
local ComboMachine = Loader.load("logic", "combat/ComboMachine")
local Bricks = Loader.load("data", "combat/Bricks")
local Themes = Loader.load("data", "combat/Themes")
local Balance = Loader.load("data", "combat/Balance")
local Categories = Loader.load("data", "combat/Categories")
local WeaponCatalog = Loader.load("data", "WeaponCatalog")

local function problems(list)
	if #list > 0 then
		error(#list .. " problèmes :\n  " .. table.concat(list, "\n  ", 1, math.min(#list, 12)), 0)
	end
end

return function()
	describe("profils d'armes", function()
		it("donne à chaque arme un profil complet et borné", function()
			local bad = {}
			for _, weapon in WeaponCatalog.weapons do
				local profile = Profiles.get(weapon.id)
				if Themes.list[profile.theme] == nil then
					table.insert(bad, weapon.id .. " : thème inconnu")
				end
				if profile.speed < Balance.speed.min or profile.speed > Balance.speed.max then
					table.insert(bad, weapon.id .. " : vitesse hors bornes")
				end
				if profile.scale < Balance.scale.min or profile.scale > Balance.scale.max then
					table.insert(bad, weapon.id .. " : échelle hors bornes")
				end
			end
			problems(bad)
		end)

		it("est déterministe et varie d'une arme à l'autre", function()
			local first = Profiles.get("epe_11")
			local second = Profiles.get("epe_14")
			local third = Profiles.get("epe_15")
			expect(first.theme).to.equal("braise")
			expect(second.theme).to.equal("lumiere")
			expect(third.theme).to.equal("ombre")
			local looks = {}
			local distinct = 0
			for _, weapon in WeaponCatalog.weapons do
				local p = Profiles.get(weapon.id)
				local key = table.concat({
					p.theme,
					p.trail,
					p.arc,
					p.primary[1],
					p.primary[2],
					p.primary[3],
					p.speed,
					p.scale,
				}, ",")
				if not looks[key] then
					looks[key] = true
					distinct += 1
				end
			end
			expect(distinct).to.be.greaterThan(#WeaponCatalog.weapons - 4)
		end)

		it("donne à chaque arme un ultime valide et propre à elle", function()
			local bad = {}
			local seen = {}
			for _, weapon in WeaponCatalog.weapons do
				local ultimate = Profiles.ultimate(weapon.id)
				local family = Categories.get(weapon.category).moveset.family
				if #ultimate.steps < 1 or #ultimate.steps > 4 then
					table.insert(bad, weapon.id .. " : " .. #ultimate.steps .. " étapes")
				end
				for _, step in ultimate.steps do
					if not table.find(Bricks.families[family], step.brick) then
						table.insert(bad, weapon.id .. " : brique hors famille " .. step.brick)
					end
					for _, message in Bricks.validate(step.brick, step.params) do
						table.insert(bad, weapon.id .. " " .. message)
					end
				end
				local key = Profiles.signature(weapon.category, ultimate.steps)
				if seen[key] then
					table.insert(bad, weapon.id .. " : même ultime que " .. seen[key])
				end
				seen[key] = weapon.id
			end
			problems(bad)
		end)

		it("rattache chaque arme à une catégorie existante et à un visuel complet", function()
			local bad = {}
			local perCategory = {}
			for _, weapon in WeaponCatalog.weapons do
				if not table.find(Categories.order, weapon.category) then
					table.insert(bad, weapon.id .. " : catégorie inconnue " .. weapon.category)
					continue
				end
				perCategory[weapon.category] = (perCategory[weapon.category] or 0) + 1
				local profile = Profiles.get(weapon.id)
				for _, field in { "primary", "secondary", "glow" } do
					local color = profile[field]
					if type(color) ~= "table" or #color ~= 3 then
						table.insert(bad, weapon.id .. " : couleur absente " .. field)
					end
				end
				for _, field in { "trail", "arc", "impact" } do
					if type(profile[field]) ~= "string" or profile[field] == "" then
						table.insert(bad, weapon.id .. " : champ absent " .. field)
					end
				end
			end
			for _, id in Categories.order do
				if (perCategory[id] or 0) < 26 then
					table.insert(bad, id .. " : " .. (perCategory[id] or 0) .. " armes")
				end
			end
			problems(bad)
		end)

		it("compile les ultimes de toutes les armes", function()
			local bad = {}
			for _, weapon in WeaponCatalog.weapons do
				for _, step in Profiles.ultimate(weapon.id).steps do
					local action = Moveset.brick(weapon.category, step.brick, step.params)
					if #action.hits == 0 then
						table.insert(bad, weapon.id .. " " .. step.brick .. " : aucun impact")
					end
					for _, hit in action.hits do
						if hit.t < 0 or hit.t > action.duration then
							table.insert(
								bad,
								weapon.id .. " " .. step.brick .. " : impact hors durée"
							)
						end
					end
					if action.cancelAt > action.duration then
						table.insert(bad, weapon.id .. " " .. step.brick .. " : annulation tardive")
					end
				end
			end
			problems(bad)
		end)
	end)

	describe("hitbox et enchaînement", function()
		local function query(extra)
			local q = { x = 0, z = 0, dirX = 0, dirZ = -1 }
			for k, v in extra or {} do
				q[k] = v
			end
			return q
		end

		it("touche devant et pas derrière avec un cône", function()
			local cone = { kind = "Cone", range = 6, angle = 90 }
			expect(Hitbox.test(cone, query(), 0, -5, 0)).to.equal(true)
			expect(Hitbox.test(cone, query(), 0, 5, 0)).to.equal(false)
			expect(Hitbox.test(cone, query(), 6, -1, 0)).to.equal(false)
			expect(Hitbox.test(cone, query(), 0, -9, 0)).to.equal(false)
			expect(Hitbox.test(cone, query(), 0, -7, 2)).to.equal(true)
		end)

		it("suit la direction et la largeur d'une ligne", function()
			local line = { kind = "Box", range = 10, width = 3 }
			local east = query({ dirX = 1, dirZ = 0 })
			expect(Hitbox.test(line, east, 9, 1, 0)).to.equal(true)
			expect(Hitbox.test(line, east, 9, 3, 0)).to.equal(false)
			expect(Hitbox.test(line, east, -3, 0, 0)).to.equal(false)
		end)

		it("décale une sphère et vise une zone", function()
			expect(Hitbox.test({ kind = "Sphere", radius = 3, offset = 5 }, query(), 0, -7, 0)).to.equal(
				true
			)
			expect(
				Hitbox.test({ kind = "Area", radius = 4 }, query({ aimX = 20, aimZ = 0 }), 21, 2, 0)
			).to.equal(true)
			expect(
				Hitbox.test({ kind = "Area", radius = 4 }, query({ aimX = 20, aimZ = 0 }), 0, 0, 0)
			).to.equal(false)
			local x, z = Hitbox.clampAim(0, 0, 100, 0, 30)
			expect(x).to.equal(30)
			expect(z).to.equal(0)
		end)

		it(
			"refuse le coup suivant avant la fenêtre et revient au premier après l'attente",
			function()
				local steps = { { duration = 0.4 }, { duration = 0.4 }, { duration = 0.6 } }
				local machine = ComboMachine.new()
				expect(ComboMachine.peek(machine, steps, 0, 0.8, 0.1)).to.equal(1)
				ComboMachine.commit(machine, steps, 1, 0, 1, 0.6)
				expect(ComboMachine.peek(machine, steps, 0.05, 0.8, 0.1)).to.equal(nil)
				expect(ComboMachine.peek(machine, steps, 0.2, 0.8, 0.1)).to.equal(2)
				ComboMachine.commit(machine, steps, 2, 0.3, 1, 0.6)
				expect(ComboMachine.peek(machine, steps, 1.2, 0.8, 0.1)).to.equal(3)
				expect(ComboMachine.peek(machine, steps, 2.0, 0.8, 0.1)).to.equal(1)
				ComboMachine.commit(machine, steps, 3, 2.0, 1, 0.6)
				expect(ComboMachine.peek(machine, steps, 2.5, 0.8, 0.1)).to.equal(1)
				ComboMachine.reset(machine)
				expect(ComboMachine.peek(machine, steps, 2.5, 0.8, 0.1)).to.equal(1)
			end
		)

		it("raccourcit le coup avec une arme plus rapide", function()
			local steps = { { duration = 0.4 }, { duration = 0.4 } }
			local machine = ComboMachine.new()
			ComboMachine.commit(machine, steps, 1, 0, 1.1, 0.6)
			expect(machine.endsAt).to.be.near(0.4 / 1.1, 1e-6)
		end)

		it("garde un poids par coup et une forme par coup dans l'équilibrage", function()
			local bad = {}
			for _, id in Categories.order do
				local data = Balance.categories[id]
				local set = Moveset.get(id)
				if
					data == nil
					or #data.weights ~= #set.combo
					or #data.steps ~= #set.combo
					or #data.knockback ~= #set.combo
				then
					table.insert(bad, id .. " : équilibrage incomplet")
				end
			end
			problems(bad)
		end)
	end)
end
