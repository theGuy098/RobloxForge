--!nocheck
-- Poses des pattes des Crustace, Hexapode et Octopode (poses/Arthropode, branchées par Poses.compute).
local Poses
if game ~= nil then
	Poses =
		require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").logic.monstres.Poses)
else
	Poses = require("../src/shared/logic/monstres/Poses")
end

local PARAMS = { amplitude = 1, posture = 1, phase = 0 }
local MORPHOTYPES = { "Crustace", "Hexapode", "Octopode" }
local ANIMS =
	{ "repos", "marche", "course", "reaction", "etourdi", "mort", "m1", "charge", "cone_frappe" }
local PATTES = {
	Crustace = { "P1", "P2", "P3" },
	Hexapode = { "Av", "Mi", "Ar" },
	Octopode = { "P1", "P2", "P3", "P4" },
}

local function rot(pose, nom, axe)
	local t = pose[nom]
	return if t then t[axe] or 0 else 0
end

local function pasMax(pose)
	local m = 0
	for _, t in pose do
		for _, axe in { "rx", "ry", "rz" } do
			m = math.max(m, math.abs(t[axe] or 0))
		end
	end
	return m
end

return function()
	describe("Arthropode : pattes", function()
		it("chaque morphotype pose toutes ses paires de pattes en marche", function()
			for _, mo in MORPHOTYPES do
				local pose = Poses.compute(mo, "marche", 0.3, PARAMS)
				for _, p in PATTES[mo] do
					for _, c in { "G", "D" } do
						expect(pose[p .. "Cuisse" .. c] ~= nil).to.equal(true)
						expect(pose[p .. "Tarse" .. c] ~= nil).to.equal(true)
					end
				end
			end
		end)

		it(
			"les pattes bougent vraiment : la cuisse avant balance d'au moins 0,25 rad en un cycle",
			function()
				for _, mo in MORPHOTYPES do
					local p1 = PATTES[mo][1]
					local lo, hi = math.huge, -math.huge
					for i = 0, 19 do
						local pose = Poses.compute(mo, "marche", i / 20, PARAMS)
						local ry = rot(pose, p1 .. "CuisseG", "ry")
						lo, hi = math.min(lo, ry), math.max(hi, ry)
					end
					expect(hi - lo >= 0.5).to.equal(true)
				end
			end
		)

		it(
			"deux groupes en opposition : la patte gauche et la droite d'une paire sont décalées d'un demi-cycle",
			function()
				for _, mo in MORPHOTYPES do
					local p1 = PATTES[mo][1]
					for i = 0, 9 do
						local t = i / 10
						local pose = Poses.compute(mo, "marche", t, PARAMS)
						local autre = Poses.compute(mo, "marche", t + 0.5, PARAMS)
						-- la gauche à t est la droite à t + 0,5, au signe près du côté
						local a = rot(pose, p1 .. "CuisseG", "ry")
						local b = rot(autre, p1 .. "CuisseD", "ry")
						expect(math.abs(a + b) < 1e-6 or math.abs(a - b) < 1e-6).to.equal(true)
					end
				end
			end
		)

		it(
			"en tripod, au moins un côté et une paire reposent : jamais toutes les pattes levées",
			function()
				for _, mo in MORPHOTYPES do
					for i = 0, 19 do
						local pose = Poses.compute(mo, "marche", i / 20, PARAMS)
						local posees = 0
						for _, p in PATTES[mo] do
							for _, c in { "G", "D" } do
								if math.abs(rot(pose, p .. "Cuisse" .. c, "rz")) < 0.05 then
									posees += 1
								end
							end
						end
						expect(posees >= 2).to.equal(true)
					end
				end
			end
		)

		it(
			"l'amplitude des pattes reste bornée (aucune patte retournée) pour toutes les animations",
			function()
				for _, mo in MORPHOTYPES do
					for _, anim in ANIMS do
						for i = 0, 10 do
							local pose = Poses.compute(mo, anim, i * 0.17, PARAMS)
							expect(pasMax(pose) <= 3.5).to.equal(true)
							for nom, t in pose do
								if string.find(nom, "Cuisse") or string.find(nom, "Tarse") then
									expect(math.abs(t.ry or 0) <= 1.1).to.equal(true)
									expect(math.abs(t.rz or 0) <= 1.1).to.equal(true)
								end
							end
						end
					end
				end
			end
		)

		it("l'amplitude du catalogue règle les pas", function()
			local p0 =
				Poses.compute("Hexapode", "marche", 0.25, { amplitude = 0, posture = 1, phase = 0 })
			local p1 = Poses.compute("Hexapode", "marche", 0.25, PARAMS)
			expect(math.abs(rot(p0, "AvCuisseG", "ry")) < 1e-9).to.equal(true)
			expect(math.abs(rot(p1, "AvCuisseG", "ry")) > 0.1).to.equal(true)
		end)

		it(
			"le crabe ferme ses pinces au coup (m1) ; l'araignée fouette de son dard ; l'insecte claque des mandibules",
			function()
				local pinces, dard, mandibules = 0, 0, 0
				for i = 0, 10 do
					local c = Poses.compute("Crustace", "m1", i * 0.05, PARAMS)
					pinces = math.max(pinces, math.abs(rot(c, "PinceMainG", "ry")))
					local o = Poses.compute("Octopode", "m1", i * 0.05, PARAMS)
					dard = math.max(dard, math.abs(rot(o, "Dard", "rx")))
					local h = Poses.compute("Hexapode", "m1", i * 0.05, PARAMS)
					mandibules = math.max(mandibules, math.abs(rot(h, "Mandibules", "rx")))
				end
				expect(pinces > 0.3).to.equal(true)
				expect(dard > 0.3).to.equal(true)
				expect(mandibules > 0.2).to.equal(true)
			end
		)

		it("mort : le corps se retourne comme avant et les pattes se replient", function()
			for _, mo in MORPHOTYPES do
				local debut = Poses.compute(mo, "mort", 0, PARAMS)
				local fin = Poses.compute(mo, "mort", 1.4, PARAMS)
				expect(math.abs(fin.Racine.rx - math.pi) < 0.01).to.equal(true)
				expect(math.abs(rot(debut, PATTES[mo][1] .. "CuisseG", "rz")) < 0.2).to.equal(true)
				expect(math.abs(rot(fin, PATTES[mo][1] .. "CuisseG", "rz")) > 0.7).to.equal(true)
			end
		end)

		it(
			"le corps (Racine) est celui de Generique : rien ne change pour un modèle d'un bloc",
			function()
				local Generique = require(
					if game ~= nil
						then game:GetService("ReplicatedStorage")
							:WaitForChild("Shared").logic.monstres.poses.Generique
						else "../src/shared/logic/monstres/poses/Generique"
				)
				for _, anim in { "repos", "marche", "m1", "reaction" } do
					local a = Poses.compute("Crustace", anim, 0.4, PARAMS)
					local b = Generique.sample(anim, 0.4, PARAMS)
					for _, axe in { "x", "y", "z", "rx", "ry", "rz" } do
						expect((a.Racine and a.Racine[axe] or 0)).to.equal(
							(b.Racine and b.Racine[axe] or 0)
						)
					end
				end
			end
		)
	end)
end
