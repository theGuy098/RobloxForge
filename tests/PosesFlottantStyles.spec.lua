--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Flottant = Loader.load("logic", "monstres/poses/Flottant")

-- Variation maximale d'une valeur entre deux images espacées de 0,01 : au-delà, c'est un saut.
local SEUIL_SAUT = 0.1
local PAS = 0.01
local TOLERANCE = 1e-9
local TAU = 2 * math.pi

local STANDARD = { amplitude = 1, posture = 0, phase = 0 }
local PARAMS = {
	STANDARD,
	{ amplitude = 0.6, posture = -0.5, phase = 0.4 },
	{ amplitude = 1.2, posture = 1, phase = 0.85 },
}

local STYLES = {
	"griffes",
	"morsure",
	"ecrasement",
	"coup_poing",
	"coup_queue",
	"corne",
	"piqure",
	"bec",
	"lame",
	"pince",
	"tentacule",
	"crachat",
}
local ALLURES = {
	"trot",
	"lourd",
	"rampant",
	"bondissant",
	"glissant",
	"furtif",
	"boiteux",
	"tremblant",
}
local VARIANTES_CONE = {
	"souffle",
	"jet",
	"cri",
	"onde",
	"attrape",
	"tourbillon",
	"rayon",
}
local VARIANTES_CHARGE = { "bond", "roulade", "plongeon" }
local _SECONDES = {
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

-- Valeurs à plat : "Corps.y" → 0.12. Un champ absent vaut 0 (voir v).
local function plat(pose)
	local out = {}
	for joint, tr in pose do
		for champ, valeur in tr do
			out[joint .. "." .. champ] = valeur
		end
	end
	return out
end

local function image(anim, t, params)
	return plat(Flottant.sample(anim, t, params))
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
local function sautMax(anim, params, fin)
	local pire, ou = 0, ""
	local precedente = image(anim, 0, params)
	local t = PAS
	while t <= fin + 1e-9 do
		local courante = image(anim, t, params)
		local d, cle = ecart(courante, precedente)
		if d > pire then
			pire, ou = d, string.format("%s à t = %.2f", cle, t)
		end
		precedente = courante
		t += PAS
	end
	return pire, ou
end

local function finies(d)
	for _, valeur in d do
		if valeur ~= valeur or math.abs(valeur) == math.huge then
			return false
		end
	end
	return true
end

-- Signature d'un geste du M1 : ses valeurs à plusieurs instants, arrondies.
local function signatureM1(style)
	local morceaux = {}
	for _, t in { 0.1, 0.2, 0.3, 0.42, 0.5, 0.6, 0.75 } do
		local params = { amplitude = 1, posture = 0, phase = 0, style = style }
		local d = image("m1", t, params)
		local cles = {}
		for cle in d do
			table.insert(cles, cle)
		end
		table.sort(cles)
		for _, cle in cles do
			table.insert(morceaux, string.format("%.3f", d[cle]))
		end
	end
	return table.concat(morceaux, ",")
end

-- Un geste (style, allure ou variante) diffère du comportement de base sur au moins un instant.
local function different(anim, t, params, base)
	local d, cle = ecart(image(anim, t, params), image(anim, t, base))
	return d > 1e-3, cle
end

return function()
	describe("Flottant : styles, allures et variantes", function()
		it("valeurs finies : styles, allures, variantes, plusieurs t et amplitudes", function()
			for _, params in PARAMS do
				for _, style in STYLES do
					local p = {
						amplitude = params.amplitude,
						posture = params.posture,
						phase = params.phase,
						style = style,
					}
					for _, t in { 0, 0.1, 0.3, 0.45, 0.8, 2 } do
						expect(finies(image("m1", t, p))).to.equal(true)
					end
				end
				for _, allure in ALLURES do
					local p = {
						amplitude = params.amplitude,
						posture = params.posture,
						phase = params.phase,
						allure = allure,
					}
					for _, anim in { "marche", "course" } do
						for _, t in { 0, 0.13, 0.5, 1.7 } do
							expect(finies(image(anim, t, p))).to.equal(true)
						end
					end
				end
				for _, variante in VARIANTES_CONE do
					local p = {
						amplitude = params.amplitude,
						posture = params.posture,
						phase = params.phase,
						variante = variante,
					}
					for _, anim in { "cone_prepare", "cone_frappe" } do
						for _, t in { 0, 0.2, 0.5, 1.5, 3 } do
							expect(finies(image(anim, t, p))).to.equal(true)
						end
					end
				end
				for _, variante in VARIANTES_CHARGE do
					local p = {
						amplitude = params.amplitude,
						posture = params.posture,
						phase = params.phase,
						variante = variante,
					}
					for _, anim in { "charge_prepare", "charge", "charge_fin" } do
						for _, t in { 0, 0.2, 0.5, 1.5, 3 } do
							expect(finies(image(anim, t, p))).to.equal(true)
						end
					end
				end
			end
		end)

		it("M1 : au moins 8 gestes distincts parmi les styles", function()
			local vus = {}
			local nombre = 0
			for _, style in STYLES do
				local s = signatureM1(style)
				if vus[s] == nil then
					vus[s] = style
					nombre += 1
				end
			end
			expect(nombre >= 8).to.equal(true)
		end)

		it("M1 : chaque style revient au repos à la fin de son geste", function()
			local repos0 = image("m1", 0, STANDARD)
			for _, style in STYLES do
				local fin = image(
					"m1",
					0.3 + 0.62,
					{ amplitude = 1, posture = 0, phase = 0, style = style }
				)
				local d, cle = ecart(fin, repos0)
				expect(if d <= TOLERANCE then "ok" else `{style} : écart {d} sur {cle}`).to.equal(
					"ok"
				)
			end
		end)

		it("nil ou inconnu : même geste que sans champ, pour toutes les animations", function()
			local base = { amplitude = 1, posture = 0.5, phase = 0.3 }
			local inconnu = {
				amplitude = 1,
				posture = 0.5,
				phase = 0.3,
				style = "inexistant",
				allure = "inexistant",
				variante = "inexistant",
			}
			local nuls = {
				amplitude = 1,
				posture = 0.5,
				phase = 0.3,
				style = nil,
				allure = nil,
				variante = nil,
			}
			local standard = { amplitude = 1, posture = 0.5, phase = 0.3, allure = "standard" }
			local anims = {
				"marche",
				"course",
				"m1",
				"charge_prepare",
				"charge",
				"charge_fin",
				"cone_prepare",
				"cone_frappe",
			}
			for _, anim in anims do
				for _, t in { 0, 0.2, 0.5, 1.1 } do
					local a = image(anim, t, base)
					local d1 = ecart(a, image(anim, t, inconnu))
					local d2 = ecart(a, image(anim, t, nuls))
					local d3 = ecart(a, image(anim, t, standard))
					expect(if d1 <= TOLERANCE then "ok" else `{anim} inconnu : écart {d1}`).to.equal(
						"ok"
					)
					expect(if d2 <= TOLERANCE then "ok" else `{anim} nil : écart {d2}`).to.equal(
						"ok"
					)
					expect(if d3 <= TOLERANCE then "ok" else `{anim} allure standard : écart {d3}`).to.equal(
						"ok"
					)
				end
			end
		end)

		it("continuité : styles du M1, aucun saut de plus de 0,1 par 0,01 s", function()
			for _, params in PARAMS do
				for _, style in STYLES do
					local p = {
						amplitude = params.amplitude,
						posture = params.posture,
						phase = params.phase,
						style = style,
					}
					local pire, ou = sautMax("m1", p, 2)
					expect(if pire <= SEUIL_SAUT then "ok" else `{style} : saut {pire} en {ou}`).to.equal(
						"ok"
					)
				end
			end
		end)

		it("continuité : allures de marche et de course, aucun saut de plus de 0,1", function()
			for _, params in PARAMS do
				for _, allure in ALLURES do
					local p = {
						amplitude = params.amplitude,
						posture = params.posture,
						phase = params.phase,
						allure = allure,
					}
					for _, anim in { "marche", "course" } do
						local pire, ou = sautMax(anim, p, 2)
						expect(
							if pire <= SEUIL_SAUT
								then "ok"
								else `{allure} {anim} : saut {pire} en {ou}`
						).to.equal("ok")
					end
				end
			end
		end)

		it("continuité : variantes de cône et de charge, aucun saut de plus de 0,1", function()
			for _, params in PARAMS do
				for _, variante in VARIANTES_CONE do
					local p = {
						amplitude = params.amplitude,
						posture = params.posture,
						phase = params.phase,
						variante = variante,
					}
					for _, anim in { "cone_prepare", "cone_frappe" } do
						local pire, ou = sautMax(anim, p, 3)
						expect(
							if pire <= SEUIL_SAUT
								then "ok"
								else `{variante} {anim} : saut {pire} en {ou}`
						).to.equal("ok")
					end
				end
				for _, variante in VARIANTES_CHARGE do
					local p = {
						amplitude = params.amplitude,
						posture = params.posture,
						phase = params.phase,
						variante = variante,
					}
					for _, anim in { "charge_prepare", "charge", "charge_fin" } do
						local pire, ou = sautMax(anim, p, 3)
						expect(
							if pire <= SEUIL_SAUT
								then "ok"
								else `{variante} {anim} : saut {pire} en {ou}`
						).to.equal("ok")
					end
				end
			end
		end)

		it("allures : boucle de cycle conservée, sample(0) = sample(1)", function()
			for _, allure in ALLURES do
				for _, params in PARAMS do
					local p = {
						amplitude = params.amplitude,
						posture = params.posture,
						phase = params.phase,
						allure = allure,
					}
					for _, anim in { "marche", "course" } do
						local d, cle = ecart(image(anim, 0, p), image(anim, 1, p))
						expect(
							if d <= TOLERANCE
								then "ok"
								else `{allure} {anim} : écart {d} sur {cle}`
						).to.equal("ok")
					end
				end
			end
		end)

		it("allures : chacune se distingue du déplacement de base", function()
			for _, allure in ALLURES do
				local p = { amplitude = 1, posture = 0, phase = 0, allure = allure }
				local bouge = false
				for _, t in { 0.1, 0.25, 0.4, 0.6, 0.8 } do
					local oui = different("marche", t, p, STANDARD)
					if oui then
						bouge = true
					end
				end
				expect(if bouge then "ok" else `{allure} identique à marche de base`).to.equal(
					"ok"
				)
			end
		end)

		it("variantes : chacune se distingue du geste de base", function()
			for _, variante in VARIANTES_CONE do
				local p = { amplitude = 1, posture = 0, phase = 0, variante = variante }
				local bouge = false
				for _, t in { 0.1, 0.2, 0.3, 0.6, 1 } do
					if
						different("cone_frappe", t, p, STANDARD)
						or different("cone_prepare", t, p, STANDARD)
					then
						bouge = true
					end
				end
				expect(if bouge then "ok" else `{variante} identique au cône de base`).to.equal(
					"ok"
				)
			end
			for _, variante in VARIANTES_CHARGE do
				local p = { amplitude = 1, posture = 0, phase = 0, variante = variante }
				local bouge = false
				for _, t in { 0.1, 0.3, 0.6, 1 } do
					if
						different("charge", t, p, STANDARD)
						or different("charge_prepare", t, p, STANDARD)
					then
						bouge = true
					end
				end
				expect(if bouge then "ok" else `{variante} identique à la charge de base`).to.equal(
					"ok"
				)
			end
		end)

		it("tourbillon : le corps fait un tour complet pendant la frappe", function()
			local p = { amplitude = 1, posture = 0, phase = 0, variante = "tourbillon" }
			local depart = v(image("cone_frappe", 0, p), "Corps.ry")
			local fin = v(image("cone_frappe", 1.2, p), "Corps.ry")
			expect(math.abs((fin - depart) - TAU) < 1e-6).to.equal(true)
		end)

		it("bond et bondissant : le corps ne passe jamais sous le sol", function()
			local bond = { amplitude = 1.2, posture = -1, phase = 0.3, variante = "bond" }
			local bondissant = { amplitude = 1.2, posture = -1, phase = 0.3, allure = "bondissant" }
			for i = 0, 300 do
				expect(v(image("charge", i / 100, bond), "Corps.y") >= 0).to.equal(true)
				expect(v(image("marche", i / 100, bondissant), "Corps.y") >= 0).to.equal(true)
			end
		end)

		it(
			"souffle : la tête se lève pendant l'inspiration puis se projette vers l'avant",
			function()
				local p = { amplitude = 1, posture = 0, phase = 0, variante = "souffle" }
				expect(v(image("cone_prepare", 0.4, p), "Tete.rx") > 0.3).to.equal(true)
				expect(v(image("cone_frappe", 0.45, p), "Tete.z") < -0.05).to.equal(true)
			end
		)

		it(
			"M1 : une durée donnée allonge le geste de chaque style, sans changer la fin",
			function()
				for _, style in { "griffes", "pince", "crachat" } do
					local court =
						{ amplitude = 1, posture = 0, phase = 0, style = style, duree = 0.3 }
					local long =
						{ amplitude = 1, posture = 0, phase = 0, style = style, duree = 0.6 }
					local fin1 = image("m1", 0.3 + 0.62, court)
					local fin2 = image("m1", 0.6 + 0.62, long)
					local d, cle = ecart(fin1, fin2)
					expect(if d <= TOLERANCE then "ok" else `{style} : fin écart {d} sur {cle}`).to.equal(
						"ok"
					)
				end
			end
		)
	end)
end
