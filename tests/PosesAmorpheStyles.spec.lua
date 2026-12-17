--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Amorphe = Loader.load("logic", "monstres/poses/Amorphe")

local TOLERANCE = 1e-9
local SEUIL_SAUT = 0.1
local PAS = 0.01
local TAU = 2 * math.pi

local STANDARD = { amplitude = 1, posture = 0, phase = 0 }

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
	"standard",
	"trot",
	"lourd",
	"rampant",
	"bondissant",
	"glissant",
	"furtif",
	"boiteux",
	"tremblant",
}
local VARIANTES_CONE =
	{ "balayage", "souffle", "jet", "cri", "onde", "attrape", "tourbillon", "rayon" }
local VARIANTES_CHARGE = { "ruee", "bond", "roulade", "plongeon" }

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

local function image(anim, t, params)
	return plat(Amorphe.sample(anim, t, params))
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

-- Plus grand saut sur [0, fin] ; chaque image est comparée à la précédente.
local function sautMax(anim, params, fin, pas)
	local pire, ou = 0, ""
	local precedente = image(anim, 0, params)
	local t = pas
	while t <= fin + 1e-9 do
		local courante = image(anim, t, params)
		local d, cle = ecart(courante, precedente)
		if d > pire then
			pire, ou = d, string.format("%s à t = %.3f", cle, t)
		end
		precedente = courante
		t += pas
	end
	return pire, ou
end

-- Toutes les valeurs d'une image sont des nombres finis.
local function finies(d)
	for _, valeur in d do
		if valeur ~= valeur or math.abs(valeur) > 1e6 then
			return false
		end
	end
	return true
end

-- Signature d'une séquence d'images, pour comparer deux gestes.
local function signature(anim, params)
	local morceaux = {}
	for i = 0, 30 do
		local d = image(anim, i * 0.02, params)
		local cles = {}
		for cle in d do
			table.insert(cles, cle)
		end
		table.sort(cles)
		for _, cle in cles do
			table.insert(morceaux, string.format("%s=%.4f", cle, d[cle]))
		end
	end
	return table.concat(morceaux, ";")
end

-- Nombre de changements de signe de la rotation rz sur un cycle entier.
local function changementsSigne(anim, params)
	local compte = 0
	local precedent = v(image(anim, 0, params), "Corps.rz")
	for i = 1, 100 do
		local courant = v(image(anim, i / 100, params), "Corps.rz")
		if (courant > 0) ~= (precedent > 0) then
			compte += 1
		end
		precedent = courant
	end
	return compte
end

return function()
	describe("Amorphe : valeurs et continuité des gestes", function()
		it("valeurs finies pour tous les styles, allures et variantes", function()
			local cas = {}
			for _, style in STYLES do
				table.insert(
					cas,
					{ "m1", { amplitude = 1.2, posture = -1, phase = 0.4, style = style } }
				)
			end
			for _, allure in ALLURES do
				table.insert(
					cas,
					{ "marche", { amplitude = 1.2, posture = -1, phase = 0.4, allure = allure } }
				)
				table.insert(
					cas,
					{ "course", { amplitude = 1.2, posture = -1, phase = 0.4, allure = allure } }
				)
			end
			for _, variante in VARIANTES_CONE do
				table.insert(cas, {
					"cone_prepare",
					{ amplitude = 1.2, posture = -1, phase = 0.4, variante = variante },
				})
				table.insert(cas, {
					"cone_frappe",
					{ amplitude = 1.2, posture = -1, phase = 0.4, variante = variante },
				})
			end
			for _, variante in VARIANTES_CHARGE do
				for _, anim in { "charge_prepare", "charge", "charge_fin" } do
					table.insert(cas, {
						anim,
						{ amplitude = 1.2, posture = -1, phase = 0.4, variante = variante },
					})
				end
			end
			for _, c in cas do
				for i = 0, 60 do
					local t = i * 0.05
					local d = image(c[1], t, c[2])
					expect(if finies(d) then "ok" else `{c[1]} non fini à t = {t}`).to.equal("ok")
				end
			end
		end)

		it(
			"continuité M1 : aucun saut de plus de 0,1 pour chaque style, amplitude maximale",
			function()
				for _, style in STYLES do
					for _, duree in { 0.25, 0.4 } do
						local params = {
							amplitude = 1.2,
							posture = 1,
							phase = 0,
							duree = duree,
							style = style,
						}
						local pire, ou = sautMax("m1", params, duree + 0.45, PAS)
						expect(
							if pire <= SEUIL_SAUT
								then "ok"
								else `{style} (durée {duree}) : saut {pire} en {ou}`
						).to.equal("ok")
					end
				end
			end
		)

		it("continuité : allures, cône et charge variés", function()
			for _, allure in ALLURES do
				for _, anim in { "marche", "course" } do
					local params = { amplitude = 1.2, posture = 1, phase = 0.85, allure = allure }
					local pire, ou = sautMax(anim, params, 2, PAS)
					expect(
						if pire <= SEUIL_SAUT then "ok" else `{allure} {anim} : saut {pire} en {ou}`
					).to.equal("ok")
				end
			end
			for _, variante in VARIANTES_CONE do
				local params = { amplitude = 1.2, posture = 1, phase = 0, variante = variante }
				local pire, ou = sautMax("cone_prepare", params, 0.4, PAS)
				expect(
					if pire <= SEUIL_SAUT
						then "ok"
						else `cone {variante} prépa : saut {pire} en {ou}`
				).to.equal("ok")
				if variante ~= "tourbillon" then
					pire, ou = sautMax("cone_frappe", params, 0.35, PAS)
					expect(
						if pire <= SEUIL_SAUT
							then "ok"
							else `cone {variante} frappe : saut {pire} en {ou}`
					).to.equal("ok")
				end
			end
			for _, variante in { "bond", "roulade", "plongeon" } do
				local params = { amplitude = 1.2, posture = 1, phase = 0, variante = variante }
				local pire, ou = sautMax("charge", params, 2, PAS)
				expect(
					if pire <= SEUIL_SAUT then "ok" else `charge {variante} : saut {pire} en {ou}`
				).to.equal("ok")
			end
		end)

		it("tourbillon : la rotation reste continue (pas de 0,005)", function()
			local params = { amplitude = 1.2, posture = 0, phase = 0, variante = "tourbillon" }
			local pire, ou = sautMax("cone_frappe", params, 0.35, 0.005)
			expect(if pire <= SEUIL_SAUT then "ok" else `saut {pire} en {ou}`).to.equal("ok")
		end)
	end)

	describe("Amorphe : styles du M1", function()
		it("au moins 8 gestes distincts parmi les styles", function()
			local vus = {}
			local nombre = 0
			for _, style in STYLES do
				local sig =
					signature("m1", { amplitude = 1, posture = 0, phase = 0, style = style })
				if vus[sig] == nil then
					vus[sig] = true
					nombre += 1
				end
			end
			expect(if nombre >= 8 then "ok" else `{nombre} gestes distincts`).to.equal("ok")
		end)

		it("chaque style revient au repos à la fin de son geste (prép. + 0,42 s)", function()
			for _, style in STYLES do
				local fin = image(
					"m1",
					0.25 + 0.42,
					{ amplitude = 1, posture = 0, phase = 0, style = style }
				)
				local ok = math.abs(v(fin, "Echelle.x") - 1) <= TOLERANCE
					and math.abs(v(fin, "Echelle.y") - 1) <= TOLERANCE
					and math.abs(v(fin, "Echelle.z") - 1) <= TOLERANCE
					and math.abs(v(fin, "Corps.z")) <= TOLERANCE
					and math.abs(v(fin, "Corps.rx")) <= TOLERANCE
					and math.abs(v(fin, "Corps.ry")) <= TOLERANCE
					and math.abs(v(fin, "Corps.rz")) <= TOLERANCE
				expect(if ok then "ok" else `{style} ne revient pas au repos`).to.equal("ok")
			end
		end)

		it(
			"le coup reste à prép. + 0,12 s : la pose change entre la préparation et l'impact",
			function()
				for _, style in STYLES do
					local params =
						{ amplitude = 1, posture = 0, phase = 0, style = style, duree = 0.25 }
					local avant = image("m1", 0.25, params)
					local impact = image("m1", 0.25 + 0.12, params)
					local d, cle = ecart(avant, impact)
					expect(if d > 0.01 then "ok" else `{style} : pas de frappe ({cle})`).to.equal(
						"ok"
					)
				end
			end
		)

		it("amplitude nulle : le geste ne déforme rien", function()
			for _, style in STYLES do
				local pire = 0
				for i = 0, 60 do
					local d = image(
						"m1",
						i * 0.01,
						{ amplitude = 0, posture = 0, phase = 0, style = style }
					)
					for cle, valeur in d do
						local repos = if string.sub(cle, 1, 7) == "Echelle" then 1 else 0
						pire = math.max(pire, math.abs(valeur - repos))
					end
				end
				local ok = pire <= TOLERANCE
				expect(if ok then "ok" else `{style} : écart {pire}`).to.equal("ok")
			end
		end)
	end)

	describe("Amorphe : allures de déplacement", function()
		it("boucle : chaque allure se raccorde, sample(0) = sample(1)", function()
			for _, allure in ALLURES do
				for _, anim in { "marche", "course" } do
					local params = { amplitude = 1.2, posture = 1, phase = 0.3, allure = allure }
					local d, cle = ecart(image(anim, 0, params), image(anim, 1, params))
					expect(
						if d <= TOLERANCE then "ok" else `{allure} {anim} : écart {d} sur {cle}`
					).to.equal("ok")
				end
			end
		end)

		it("bondissant saute plus haut que standard, lourd moins, rampant reste bas", function()
			local function hauteurMax(allure: string): number
				local pire = -math.huge
				for i = 0, 100 do
					pire = math.max(
						pire,
						v(
							image(
								"marche",
								i / 100,
								{ amplitude = 1, posture = 0, phase = 0, allure = allure }
							),
							"Corps.y"
						)
					)
				end
				return pire
			end
			local standard = hauteurMax("standard")
			expect(hauteurMax("bondissant") > 1.5 * standard).to.equal(true)
			expect(hauteurMax("lourd") < standard).to.equal(true)
			expect(hauteurMax("rampant") < 0.5 * standard).to.equal(true)
		end)

		it("tremblant : micro-vibrations rapides sur un cycle", function()
			local compte = changementsSigne(
				"marche",
				{ amplitude = 1, posture = 0, phase = 0, allure = "tremblant" }
			)
			expect(if compte >= 10 then "ok" else `{compte} changements de signe`).to.equal("ok")
		end)

		it("lourd : la posture s'affaisse en fin de cycle (appui)", function()
			local appui = v(
				image("marche", 0.85, { amplitude = 1, posture = 0, phase = 0, allure = "lourd" }),
				"Echelle.y"
			)
			local milieu = v(
				image("marche", 0.5, { amplitude = 1, posture = 0, phase = 0, allure = "lourd" }),
				"Echelle.y"
			)
			expect(appui < milieu).to.equal(true)
		end)
	end)

	describe("Amorphe : variantes des compétences", function()
		it("souffle : la tête se relève pendant la préparation", function()
			local fin = image(
				"cone_prepare",
				0.4,
				{ amplitude = 1, posture = 0, phase = 0, variante = "souffle" }
			)
			expect(v(fin, "Corps.rx") > 0.1).to.equal(true)
		end)

		it("cri : le corps vibre pendant la frappe", function()
			local d1 = v(
				image(
					"cone_frappe",
					0.1,
					{ amplitude = 1, posture = 0, phase = 0, variante = "cri" }
				),
				"Corps.rz"
			)
			local d2 = v(
				image(
					"cone_frappe",
					0.13,
					{ amplitude = 1, posture = 0, phase = 0, variante = "cri" }
				),
				"Corps.rz"
			)
			expect(d1 ~= d2).to.equal(true)
		end)

		it("tourbillon : un tour complet pendant la frappe", function()
			local params = { amplitude = 1, posture = 0, phase = 0, variante = "tourbillon" }
			expect(v(image("cone_frappe", 0, params), "Corps.ry")).to.be.near(0, TOLERANCE)
			expect(v(image("cone_frappe", 0.35, params), "Corps.ry")).to.be.near(TAU, TOLERANCE)
		end)

		it(
			"rayon : pose tendue, membre pointé (étirement avant plus fort que la largeur)",
			function()
				local e = image(
					"cone_frappe",
					0.1,
					{ amplitude = 1, posture = 0, phase = 0, variante = "rayon" }
				)
				expect(v(e, "Echelle.z") > v(e, "Echelle.x") + 0.1).to.equal(true)
			end
		)

		it(
			"cône : chaque variante finit sa préparation dans la pose de départ de sa frappe",
			function()
				for _, variante in VARIANTES_CONE do
					if variante ~= "balayage" then
						local params =
							{ amplitude = 1.2, posture = 1, phase = 0, variante = variante }
						local d, cle = ecart(
							image("cone_prepare", 0.4, params),
							image("cone_frappe", 0, params)
						)
						expect(if d <= TOLERANCE then "ok" else `{variante} : écart {d} sur {cle}`).to.equal(
							"ok"
						)
					end
				end
			end
		)

		it(
			"charge : chaque variante finit sa préparation dans la pose de départ de la charge",
			function()
				for _, variante in { "bond", "roulade", "plongeon" } do
					local params =
						{ amplitude = 1.2, posture = 1, phase = 0.85, variante = variante }
					local d, cle =
						ecart(image("charge_prepare", 0.5, params), image("charge", 0, params))
					expect(if d <= TOLERANCE then "ok" else `{variante} : écart {d} sur {cle}`).to.equal(
						"ok"
					)
				end
			end
		)

		it("bond : les sauts de charge sont plus hauts que la ruée", function()
			local function hauteurMax(variante: string): number
				local pire = -math.huge
				for i = 0, 200 do
					pire = math.max(
						pire,
						v(
							image(
								"charge",
								i * 0.01,
								{ amplitude = 1, posture = 0, phase = 0, variante = variante }
							),
							"Corps.y"
						)
					)
				end
				return pire
			end
			expect(hauteurMax("bond") > 1.5 * hauteurMax("ruee")).to.equal(true)
		end)

		it("roulade : la rotation croît sur plusieurs tours", function()
			local params = { amplitude = 1, posture = 0, phase = 0, variante = "roulade" }
			local depart = v(image("charge", 0, params), "Corps.rx")
			local plus = v(image("charge", 3, params), "Corps.rx")
			expect(plus - depart > TAU).to.equal(true)
		end)

		it("plongeon : la charge pique (rx négatif) puis se relève (rx positif)", function()
			local params = { amplitude = 1, posture = 0, phase = 0, variante = "plongeon" }
			local bas, haut = math.huge, -math.huge
			for i = 0, 90 do
				local rx = v(image("charge", i / 100, params), "Corps.rx")
				bas = math.min(bas, rx)
				haut = math.max(haut, rx)
			end
			expect(bas < -0.2).to.equal(true)
			expect(haut > 0.2).to.equal(true)
		end)

		it("charge_fin plongeon : revient au repos", function()
			local fin = image(
				"charge_fin",
				0.6,
				{ amplitude = 1, posture = 0, phase = 0, variante = "plongeon" }
			)
			expect(v(fin, "Corps.rx")).to.be.near(0, TOLERANCE)
			expect(v(fin, "Echelle.y")).to.be.near(1, TOLERANCE)
		end)
	end)

	describe("Amorphe : retour au comportement d'origine", function()
		it(
			"sans champs (nil), ou avec valeurs neutres ou inconnues, la sortie est identique",
			function()
				local nul = { amplitude = 1, posture = 0.5, phase = 0.2 }
				local neutres = {
					{ amplitude = 1, posture = 0.5, phase = 0.2, allure = "standard" },
					{ amplitude = 1, posture = 0.5, phase = 0.2, allure = "inconnue" },
					{ amplitude = 1, posture = 0.5, phase = 0.2, style = "inconnu" },
					{ amplitude = 1, posture = 0.5, phase = 0.2, variante = "balayage" },
					{ amplitude = 1, posture = 0.5, phase = 0.2, variante = "inconnue" },
				}
				local anims = {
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
				for _, neutre in neutres do
					for _, anim in anims do
						local d, cle = ecart(image(anim, 0.3, nul), image(anim, 0.3, neutre))
						expect(if d <= TOLERANCE then "ok" else `{anim} : écart {d} sur {cle}`).to.equal(
							"ok"
						)
					end
				end
			end
		)

		it("le style, l'allure et la variante ne touchent pas le repos", function()
			local d, cle = ecart(
				image("repos", 0.7, STANDARD),
				image("repos", 0.7, {
					amplitude = 1,
					posture = 0,
					phase = 0,
					style = "griffes",
					allure = "lourd",
					variante = "souffle",
				})
			)
			expect(if d <= TOLERANCE then "ok" else `écart {d} sur {cle}`).to.equal("ok")
		end)
	end)
end
