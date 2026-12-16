--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Amorphe = Loader.load("logic", "monstres/poses/Amorphe")
local Flottant = Loader.load("logic", "monstres/poses/Flottant")

-- Variation maximale d'une valeur entre deux images espacées de 0,01 : au-delà, c'est un saut.
local SEUIL_SAUT = 0.1
local PAS = 0.01
local TOLERANCE = 1e-9

local STANDARD = { amplitude = 1, posture = 0, phase = 0 }
local PARAMS = {
	STANDARD,
	{ amplitude = 0.6, posture = -0.5, phase = 0.4 },
	{ amplitude = 1.2, posture = 1, phase = 0.85 },
}
local CYCLES = { "marche", "course" }
local SECONDES = {
	"repos",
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

-- Valeurs à plat : "Corps.y" → 0.12, "Echelle.x" → 1. Un champ absent vaut 0 (voir v).
local function plat(pose, echelle)
	local out = {}
	for joint, tr in pose do
		for champ, valeur in tr do
			out[joint .. "." .. champ] = valeur
		end
	end
	if echelle ~= nil then
		for champ, valeur in echelle do
			out["Echelle." .. champ] = valeur
		end
	end
	return out
end

local function image(module, anim, t, params)
	return plat(module.sample(anim, t, params))
end

local function v(d, cle)
	return d[cle] or 0
end

-- Plus grand écart entre deux images, et la valeur qui le porte.
local function ecart(a, b)
	local pire, ou = 0, ""
	for cle, valeur in a do
		local d = math.abs(valeur - (b[cle] or 0))
		if d > pire then
			pire, ou = d, cle
		end
	end
	for cle, valeur in b do
		if a[cle] == nil and math.abs(valeur) > pire then
			pire, ou = math.abs(valeur), cle
		end
	end
	return pire, ou
end

-- Plus grand saut sur [0, fin], un pas de 0,01 : chaque image est comparée à la précédente.
local function sautMax(module, anim, params, fin)
	local pire, ou = 0, ""
	local precedente = image(module, anim, 0, params)
	local t = PAS
	while t <= fin + 1e-9 do
		local courante = image(module, anim, t, params)
		local d, cle = ecart(courante, precedente)
		if d > pire then
			pire, ou = d, string.format("%s à t = %.2f", cle, t)
		end
		precedente = courante
		t += PAS
	end
	return pire, ou
end

-- Fonctions communes aux deux morphotypes : continuité, boucle, foulée, raccords de transition.
return function()
	local function commun(nom: string, module: any)
		describe(nom .. " : commun", function()
			it(
				"continuité : aucun saut de plus de 0,1 entre deux images espacées de 0,01",
				function()
					for _, params in PARAMS do
						for _, anim in CYCLES do
							local pire, ou = sautMax(module, anim, params, 2)
							expect(
								if pire <= SEUIL_SAUT then "ok" else `{anim} : saut {pire} en {ou}`
							).to.equal("ok")
						end
						for _, anim in SECONDES do
							local pire, ou = sautMax(module, anim, params, 3)
							expect(
								if pire <= SEUIL_SAUT then "ok" else `{anim} : saut {pire} en {ou}`
							).to.equal("ok")
						end
					end
				end
			)

			it(
				"boucle : marche et course se raccordent, sample(anim, 0) = sample(anim, 1)",
				function()
					for _, params in PARAMS do
						for _, anim in CYCLES do
							local d, cle = ecart(
								image(module, anim, 0, params),
								image(module, anim, 1, params)
							)
							expect(if d <= TOLERANCE then "ok" else `{anim} : écart {d} sur {cle}`).to.equal(
								"ok"
							)
						end
					end
				end
			)

			it(
				"phase : décale la boucle, marche(0 ; phase 0,25) = marche(0,25 ; phase 0)",
				function()
					local decale = { amplitude = 1, posture = 0, phase = 0.25 }
					local d, cle = ecart(
						image(module, "marche", 0, decale),
						image(module, "marche", 0.25, STANDARD)
					)
					expect(if d <= TOLERANCE then "ok" else `écart {d} sur {cle}`).to.equal("ok")
				end
			)

			it("foulée : positive pour marche et course, nulle pour le reste", function()
				expect(module.foulee("marche", 2) > 0).to.equal(true)
				expect(module.foulee("course", 2) > module.foulee("marche", 2)).to.equal(true)
				expect(module.foulee("marche", 4)).to.be.near(
					2 * module.foulee("marche", 2),
					TOLERANCE
				)
				for _, anim in SECONDES do
					expect(module.foulee(anim, 2)).to.equal(0)
				end
			end)

			it("amplitude nulle : le repos ne bouge pas", function()
				local immobile = { amplitude = 0, posture = 0, phase = 0 }
				local pire = sautMax(module, "repos", immobile, 6)
				expect(if pire <= TOLERANCE then "ok" else tostring(pire)).to.equal("ok")
			end)

			it("charge : la préparation finit dans la pose de départ de la charge", function()
				for _, params in PARAMS do
					local d, cle = ecart(
						image(module, "charge_prepare", 0.5, params),
						image(module, "charge", 0, params)
					)
					expect(if d <= TOLERANCE then "ok" else `écart {d} sur {cle}`).to.equal("ok")
				end
			end)

			it("cône : la préparation finit dans la pose de départ de la frappe", function()
				for _, params in PARAMS do
					local d, cle = ecart(
						image(module, "cone_prepare", 0.4, params),
						image(module, "cone_frappe", 0, params)
					)
					expect(if d <= TOLERANCE then "ok" else `écart {d} sur {cle}`).to.equal("ok")
				end
			end)

			it("animation inconnue : refusée", function()
				expect(function()
					module.sample("vol", 0, STANDARD)
				end).to.throw("animation inconnue")
			end)
		end)
	end

	commun("Amorphe", Amorphe)
	commun("Flottant", Flottant)

	describe("Amorphe : bonds, mort, M1", function()
		it("avant le bond : hauteur ×0,7 et largeur ×1,2", function()
			local e = image(Amorphe, "marche", 0.2, STANDARD)
			expect(v(e, "Echelle.y")).to.be.near(0.7, TOLERANCE)
			expect(v(e, "Echelle.x")).to.be.near(1.2, TOLERANCE)
			expect(v(e, "Echelle.z")).to.be.near(1.2, TOLERANCE)
		end)

		it("en l'air : hauteur ×1,2 et largeur ×0,9", function()
			local e = image(Amorphe, "marche", 0.5, STANDARD)
			expect(v(e, "Echelle.y")).to.be.near(1.2, TOLERANCE)
			expect(v(e, "Echelle.x")).to.be.near(0.9, TOLERANCE)
		end)

		it("réception écrasée puis petit rebond", function()
			local recu = image(Amorphe, "marche", 0.82, STANDARD)
			expect(v(recu, "Echelle.y")).to.be.near(0.7, TOLERANCE)
			local rebond = image(Amorphe, "marche", 0.9, STANDARD)
			expect(v(rebond, "Echelle.y") > 0.7).to.equal(true)
			expect(v(rebond, "Corps.y")).to.be.near(0.12 * 0.25, TOLERANCE)
		end)

		it("saut : sommet à la hauteur de marche, jamais sous le sol", function()
			expect(v(image(Amorphe, "marche", 0.58, STANDARD), "Corps.y")).to.be.near(
				0.12,
				TOLERANCE
			)
			expect(v(image(Amorphe, "course", 0.58, STANDARD), "Corps.y")).to.be.near(
				0.22,
				TOLERANCE
			)
			local plusBas = 0
			for i = 0, 200 do
				plusBas =
					math.min(plusBas, v(image(Amorphe, "marche", i / 200, STANDARD), "Corps.y"))
			end
			expect(plusBas >= -TOLERANCE).to.equal(true)
		end)

		it("bornes : hauteur dans [0,7 ; 1,2], largeur dans [0,9 ; 1,2]", function()
			for _, anim in CYCLES do
				for i = 0, 200 do
					local e = image(Amorphe, anim, i / 200, STANDARD)
					local ok = v(e, "Echelle.y") >= 0.7 - TOLERANCE
						and v(e, "Echelle.y") <= 1.2 + TOLERANCE
						and v(e, "Echelle.x") >= 0.9 - TOLERANCE
						and v(e, "Echelle.x") <= 1.2 + TOLERANCE
						and v(e, "Echelle.z") >= 0.9 - TOLERANCE
						and v(e, "Echelle.z") <= 1.2 + TOLERANCE
					expect(if ok then "ok" else `{anim} hors bornes à {i / 200}`).to.equal("ok")
				end
			end
		end)

		it("repos : respiration et tremblement restent légers", function()
			for i = 0, 600 do
				local t = i * 0.01
				local e = image(Amorphe, "repos", t, STANDARD)
				local ok = math.abs(v(e, "Echelle.y") - 1) <= 0.02 + TOLERANCE
					and math.abs(v(e, "Corps.rz")) <= 0.015 + TOLERANCE
					and math.abs(v(e, "Corps.x")) <= 0.004 + TOLERANCE
				expect(if ok then "ok" else `repos hors bornes à t = {t}`).to.equal("ok")
			end
		end)

		it("réaction : recule, puis revient au repos à la fin de sa durée", function()
			local milieu = image(Amorphe, "reaction", 0.175, STANDARD)
			expect(v(milieu, "Corps.rx") > 0.1).to.equal(true)
			for _, t in { 0.35, 1.0 } do
				local fin = image(Amorphe, "reaction", t, STANDARD)
				expect(v(fin, "Corps.rx")).to.be.near(0, TOLERANCE)
				expect(v(fin, "Echelle.y")).to.be.near(1, TOLERANCE)
			end
		end)

		it("mort : s'affaisse en flaque, puis reste à plat", function()
			expect(v(image(Amorphe, "mort", 0, STANDARD), "Echelle.y")).to.be.near(1, TOLERANCE)
			local plat0 = image(Amorphe, "mort", 0.9, STANDARD)
			expect(v(plat0, "Echelle.y")).to.be.near(0.25, TOLERANCE)
			expect(v(plat0, "Echelle.x")).to.be.near(1.8, TOLERANCE)
			expect(v(image(Amorphe, "mort", 2, STANDARD), "Echelle.y")).to.be.near(0.25, TOLERANCE)
			local precedent = 1
			for i = 0, 90 do
				local y = v(image(Amorphe, "mort", i * 0.01, STANDARD), "Echelle.y")
				expect(y <= precedent + TOLERANCE).to.equal(true)
				precedent = y
			end
		end)

		it("M1 : se gonfle, s'écrase vers l'avant, puis revient", function()
			expect(v(image(Amorphe, "m1", 0.125, STANDARD), "Echelle.y") > 1).to.equal(true)
			local choc = image(Amorphe, "m1", 0.37, STANDARD)
			expect(v(choc, "Echelle.y")).to.be.near(0.6, TOLERANCE)
			expect(v(choc, "Corps.z")).to.be.near(-0.12, TOLERANCE)
			local fin = image(Amorphe, "m1", 0.67, STANDARD)
			expect(v(fin, "Echelle.y")).to.be.near(1, TOLERANCE)
			expect(v(fin, "Corps.z")).to.be.near(0, TOLERANCE)
		end)

		it("M1 : une durée donnée allonge la préparation", function()
			local longue = { amplitude = 1, posture = 0, phase = 0, duree = 0.4 }
			expect(v(image(Amorphe, "m1", 0.35, longue), "Echelle.y") > 1).to.equal(true)
		end)

		it("charge_fin : revient au repos", function()
			local fin = image(Amorphe, "charge_fin", 0.6, STANDARD)
			expect(v(fin, "Echelle.y")).to.be.near(1, TOLERANCE)
			expect(v(fin, "Corps.rx")).to.be.near(0, TOLERANCE)
		end)

		it("posture haute : le repos est plus haut, posture basse : plus bas", function()
			local haut = image(Amorphe, "repos", 0, { amplitude = 1, posture = 1, phase = 0 })
			local bas = image(Amorphe, "repos", 0, { amplitude = 1, posture = -1, phase = 0 })
			expect(v(haut, "Echelle.y") > v(bas, "Echelle.y")).to.equal(true)
		end)
	end)

	describe("Flottant : ondulation, vol, M1", function()
		it(
			"ondulation : 0,3 à 0,6 stud crête à crête pour une taille de référence de 3 studs",
			function()
				local bas, haut = math.huge, -math.huge
				for i = 0, 200 do
					local y = v(image(Flottant, "repos", i * 0.01, STANDARD), "Corps.y")
					bas, haut = math.min(bas, y), math.max(haut, y)
				end
				local etendue = (haut - bas) * 3
				expect(if etendue >= 0.3 and etendue <= 0.6 then "ok" else tostring(etendue)).to.equal(
					"ok"
				)
			end
		)

		it("rotation légère : |ry| ≤ 0,1 au repos", function()
			for i = 0, 400 do
				local ry = v(image(Flottant, "repos", i * 0.01, STANDARD), "Corps.ry")
				expect(math.abs(ry) <= 0.1 + TOLERANCE).to.equal(true)
			end
		end)

		it("jamais sous le sol, sauf à la mort", function()
			for _, anim in CYCLES do
				for i = 0, 300 do
					local y = v(image(Flottant, anim, i / 100, STANDARD), "Corps.y")
					expect(y >= -TOLERANCE).to.equal(true)
				end
			end
			for _, anim in SECONDES do
				if anim ~= "mort" then
					for i = 0, 300 do
						local y = v(image(Flottant, anim, i / 100, STANDARD), "Corps.y")
						expect(y >= -TOLERANCE).to.equal(true)
					end
				end
			end
		end)

		it("marche : une ondulation par cycle, sommet au quart du cycle", function()
			expect(v(image(Flottant, "marche", 0.25, STANDARD), "Corps.y")).to.be.near(
				0.2,
				TOLERANCE
			)
		end)

		it("M1 : le bras droit part vers l'avant et lance l'orbe", function()
			local pire = -math.huge
			for i = 0, 200 do
				pire = math.max(pire, v(image(Flottant, "m1", i * 0.005, STANDARD), "BrasD.rx"))
			end
			expect(if pire >= 1.85 and pire <= 2 then "ok" else tostring(pire)).to.equal("ok")
		end)

		it("mort : s'effondre au sol", function()
			local fin = image(Flottant, "mort", 1, STANDARD)
			expect(v(fin, "Corps.y")).to.be.near(0, TOLERANCE)
			expect(v(fin, "Corps.rx")).to.be.near(-0.9, TOLERANCE)
		end)

		it("charge_fin : revient au repos", function()
			local fin = image(Flottant, "charge_fin", 0.6, STANDARD)
			expect(v(fin, "Corps.rx")).to.be.near(0, TOLERANCE)
			expect(v(fin, "BrasD.rx")).to.be.near(0, TOLERANCE)
		end)
	end)
end
