--!nocheck
-- Poses du Serpentiforme (murène, lamproie, serpents) : ondulation continue de Tete à S7, annonce en S, fente, mort enroulée.
local Poses
if game ~= nil then
	Poses =
		require(game:GetService("ReplicatedStorage"):WaitForChild("Shared").logic.monstres.Poses)
else
	Poses = require("../src/shared/logic/monstres/Poses")
end

local ARTICULATIONS = { "Tete", "S1", "S2", "S3", "S4", "S5", "S6", "S7" }
local ANIMS = {
	"repos",
	"marche",
	"course",
	"reaction",
	"etourdi",
	"mort",
	"m1",
	"charge_prepare",
	"charge",
	"charge_fin",
	"cone_prepare",
	"cone_frappe",
}
local CHAMPS = { "x", "y", "z", "rx", "ry", "rz" }
local SEUIL_SAUT = 0.1 -- variation maximale d'une valeur entre deux images espacées de 0,01
local PARAMS = {
	{ amplitude = 0.4, posture = 0, phase = 0 },
	{ amplitude = 1, posture = 0, phase = 0.3 },
	{ amplitude = 1.4, posture = 1, phase = 0.7 },
}

local function pose(anim: string, t: number, params, prep: number?)
	local p = table.clone(params)
	p.duree = prep
	local resultat = Poses.compute("Serpentiforme", anim, t, p)
	return resultat
end

local function valeur(p, joint: string, champ: string): number
	return (p[joint] and p[joint][champ]) or 0
end

-- Plus grand écart d'une valeur de pose entre deux images de 0,01 (t en cycles pour la marche et la course).
local function sautMax(anim: string, params, fin: number, prep: number?)
	local pire, ou = 0, ""
	local precedente = pose(anim, 0, params, prep)
	local t = 0.01
	while t <= fin + 1e-9 do
		local courante = pose(anim, t, params, prep)
		for _, joint in ARTICULATIONS do
			for _, champ in CHAMPS do
				local d =
					math.abs(valeur(courante, joint, champ) - valeur(precedente, joint, champ))
				if d > pire then
					pire, ou = d, string.format("%s.%s à t = %.2f", joint, champ, t)
				end
			end
		end
		precedente = courante
		t += 0.01
	end
	return pire, ou
end

local function amplitudeMax(anim: string, params, fin: number, joint: string, champ: string)
	local m = 0
	local t = 0
	while t <= fin do
		m = math.max(m, math.abs(valeur(pose(anim, t, params), joint, champ)))
		t += 0.05
	end
	return m
end

return function()
	describe("Serpentiforme : module", function()
		it("a son propre module de poses", function()
			local generique = Poses.pour("Zzz")
			expect(Poses.pour("Serpentiforme") ~= generique).to.equal(true)
		end)

		it(
			"découpe le M1 comme Amorphe et Flottant : préparation, coup à + 0,12 s, fin à + 0,62 s",
			function()
				local duree, coup, fin = Poses.decoupeM1("Serpentiforme", 0.45, 1.2)
				expect(duree).to.equal(0.45)
				expect(coup).to.be.near(0.57, 1e-9)
				expect(fin).to.be.near(1.07, 1e-9)
			end
		)

		it("la marche et la course avancent, les autres animations non", function()
			expect(Poses.foulee("Serpentiforme", "marche", 4) > 0).to.equal(true)
			expect(
				Poses.foulee("Serpentiforme", "course", 4)
					> Poses.foulee("Serpentiforme", "marche", 4)
			).to.equal(true)
			expect(Poses.foulee("Serpentiforme", "repos", 4)).to.equal(0)
		end)
	end)

	describe("Serpentiforme : poses", function()
		it("les 12 animations donnent des valeurs finies pour les 8 articulations", function()
			for _, params in PARAMS do
				for _, anim in ANIMS do
					for _, t in { 0, 0.1, 0.3, 0.8, 2 } do
						local p = pose(anim, t, params, 0.4)
						for _, joint in ARTICULATIONS do
							expect(p[joint] ~= nil).to.equal(true)
							for _, champ in CHAMPS do
								local v = valeur(p, joint, champ)
								expect(v == v and math.abs(v) < 10).to.equal(true)
							end
						end
					end
				end
			end
		end)

		it("continuité : aucun saut de plus de 0,1 par 0,01 pour toutes les animations", function()
			for _, params in PARAMS do
				for _, anim in ANIMS do
					for _, prep in { 0.3, 0.45, 0.7 } do
						local pire, ou = sautMax(anim, params, 2, prep)
						expect(
							if pire <= SEUIL_SAUT
								then "ok"
								else `{anim} prép {prep} : saut {pire} en {ou}`
						).to.equal("ok")
					end
				end
			end
		end)

		it(
			"ondulation continue : le corps bouge au repos et plus encore en marche, sur toutes les articulations",
			function()
				local params = PARAMS[2]
				for _, joint in { "Tete", "S1", "S3", "S5", "S7" } do
					local repos = math.max(
						amplitudeMax("repos", params, 3, joint, "ry"),
						amplitudeMax("repos", params, 3, joint, "rz")
					)
					local marche = math.max(
						amplitudeMax("marche", params, 1, joint, "ry"),
						amplitudeMax("marche", params, 1, joint, "rz")
					)
					expect(repos > 0.02).to.equal(true)
					expect(marche > repos).to.equal(true)
				end
			end
		)

		it("l'onde descend le corps : les articulations ne sont pas en phase", function()
			local p = pose("marche", 0.1, PARAMS[2])
			expect(math.abs(valeur(p, "Tete", "ry") - valeur(p, "S3", "ry")) > 0.02).to.equal(true)
			-- la crête de S3 arrive plus tard que celle de Tete
			local function crete(joint: string): number
				local meilleur, tm = -1, 0
				for i = 0, 99 do
					local v = valeur(pose("marche", i / 100, PARAMS[2]), joint, "ry")
					if v > meilleur then
						meilleur, tm = v, i / 100
					end
				end
				return tm
			end
			local d = (crete("S3") - crete("Tete")) % 1
			expect(d > 0.05 and d < 0.95).to.equal(true)
		end)

		it("cou dressé qui balance : la tête se balance au repos", function()
			local mini, maxi = math.huge, -math.huge
			for i = 0, 83 do
				local v = valeur(pose("repos", i * 0.05, PARAMS[2]), "Tete", "rz")
				mini, maxi = math.min(mini, v), math.max(maxi, v)
			end
			expect(maxi - mini > 0.06).to.equal(true)
		end)

		it("M1 : annonce par recul en S, puis fente rapide de la tête vers l'avant", function()
			local prep = 0.45
			local fin = pose("m1", prep, PARAMS[2], prep)
			-- S : les tangages alternent de signe le long du cou
			expect(valeur(fin, "Tete", "rx") > 0.15).to.equal(true)
			expect(valeur(fin, "S1", "rx") < -0.15).to.equal(true)
			expect(valeur(fin, "S2", "rx") > 0.15).to.equal(true)
			-- la tête est reculée, puis la fente la porte en avant (-Z) en 0,12 s
			local coup = pose("m1", prep + 0.12, PARAMS[2], prep)
			expect(valeur(fin, "Tete", "z") > 0.02).to.equal(true)
			expect(valeur(coup, "Tete", "z") < -0.05).to.equal(true)
			expect(valeur(coup, "Tete", "rx") < 0).to.equal(true)
			-- l'annonce ne bouge pas la tête vers l'avant avant le coup
			for _, t in { 0.1, 0.2, 0.3, 0.4 } do
				expect(valeur(pose("m1", t, PARAMS[2], prep), "Tete", "z") >= -0.01).to.equal(true)
			end
		end)

		it("M1 : tout revient au repos à la fin du geste", function()
			local prep = 0.3
			local repos = pose("repos", 0, PARAMS[2])
			local fin = pose("m1", prep + 0.62 + 0.01, PARAMS[2], prep)
			for _, joint in ARTICULATIONS do
				for _, champ in CHAMPS do
					expect(valeur(fin, joint, champ)).to.be.near(valeur(repos, joint, champ), 1e-6)
				end
			end
		end)

		it("mort : le corps s'enroule au sol, sans à-coup, et reste enroulé", function()
			local params = PARAMS[2]
			local debut, fin = pose("mort", 0, params), pose("mort", 3, params)
			local lacet = 0
			for _, joint in ARTICULATIONS do
				lacet += valeur(fin, joint, "ry")
				expect(valeur(debut, joint, "ry")).to.be.near(0, 1e-9)
			end
			expect(lacet > 3).to.equal(true)
			expect(valeur(fin, "Tete", "rx") < -0.2).to.equal(true) -- la tête retombe
			local apres = pose("mort", 5, params)
			expect(valeur(apres, "S3", "ry")).to.be.near(valeur(fin, "S3", "ry"), 1e-9)
		end)

		it("une animation inconnue donne le repos", function()
			local a, b = pose("danse", 0.7, PARAMS[2]), pose("repos", 0.7, PARAMS[2])
			expect(valeur(a, "S2", "ry")).to.equal(valeur(b, "S2", "ry"))
		end)
	end)
end
