--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Generique = Loader.load("logic", "monstres/poses/Generique")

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
local VARIANTES_CONE = { "souffle", "jet", "cri", "onde", "attrape", "tourbillon", "rayon" }
local VARIANTES_CHARGE = { "ruee", "bond", "roulade", "plongeon" }
local CHAMPS = { "x", "y", "z", "rx", "ry", "rz" }
local PERIODE_CHARGE = 0.5

local BASE = { amplitude = 1.3, posture = 1.1, phase = 0.4 }
local EXTREMES = {
	{ amplitude = 0.3, posture = 0.5, phase = 0.5 },
	{ amplitude = 2, posture = 1.5, phase = 0, duree = 0.25 },
	{ amplitude = 1.8, posture = 1.4, phase = 0.9, duree = 0.8 },
}

local function avec(champs)
	local p = { amplitude = BASE.amplitude, posture = BASE.posture, phase = BASE.phase }
	for cle, valeur in champs do
		p[cle] = valeur
	end
	return p
end

local function valeur(pose, nom, champ): number
	local tr = pose[nom]
	if tr == nil then
		return 0
	end
	return tr[champ] or 0
end

local function articulations(a, b)
	local noms = {}
	for nom in a do
		noms[nom] = true
	end
	for nom in b do
		noms[nom] = true
	end
	return noms
end

-- Plus grand écart entre deux poses (toutes articulations, tous champs).
local function ecart(a, b): (number, string)
	local pire, ou = 0, ""
	for nom in articulations(a, b) do
		for _, champ in CHAMPS do
			local d = math.abs(valeur(a, nom, champ) - valeur(b, nom, champ))
			if d > pire then
				pire, ou = d, nom .. "." .. champ
			end
		end
	end
	return pire, ou
end

local function ecartEchelle(a, b): number
	if a == nil or b == nil then
		return 0
	end
	return math.max(math.abs(a.x - b.x), math.abs(a.y - b.y), math.abs(a.z - b.z))
end

-- Signature d'un geste : toutes les valeurs de la pose à plusieurs instants.
local function signature(anim: string, params, temps): { number }
	local liste = {}
	for _, t in temps do
		local pose, echelle = Generique.sample(anim, t, params)
		for nom in pose do
			for _, champ in CHAMPS do
				table.insert(liste, valeur(pose, nom, champ))
			end
		end
		if echelle ~= nil then
			table.insert(liste, echelle.x)
			table.insert(liste, echelle.y)
			table.insert(liste, echelle.z)
		end
	end
	return liste
end

local function ecartSignatures(a: { number }, b: { number }): number
	local pire = 0
	for i = 1, math.min(#a, #b) do
		pire = math.max(pire, math.abs(a[i] - b[i]))
	end
	return pire
end

local function verifier(liste)
	if #liste > 0 then
		local montre = {}
		for i = 1, math.min(#liste, 12) do
			table.insert(montre, liste[i])
		end
		error(#liste .. " problèmes :\n  " .. table.concat(montre, "\n  "), 0)
	end
end

local function fini(v: number): boolean
	return v == v and math.abs(v) < 1000
end

-- Temps d'échantillonnage : secondes pour le m1 et les compétences, cycles pour marche et course.
local TEMPS_SECONDES = { 0, 0.02, 0.1, 0.25, 0.4, 0.5, 0.65, 0.8, 1.2, 2.5 }
local TEMPS_CYCLES = { 0, 0.05, 0.2, 0.37, 0.5, 0.63, 0.9, 1 }

return function()
	describe("Generique : styles, allures et variantes", function()
		describe("valeurs finies", function()
			it("styles du m1, allures, variantes : aucun NaN ni valeur énorme", function()
				local liste = {}
				local function examiner(anim, temps, params, libelle)
					for _, t in temps do
						local pose, echelle = Generique.sample(anim, t, params)
						for nom in pose do
							for _, champ in CHAMPS do
								if not fini(valeur(pose, nom, champ)) then
									table.insert(
										liste,
										string.format("%s t=%.3f : %s.%s", libelle, t, nom, champ)
									)
								end
							end
						end
						if echelle ~= nil then
							for _, champ in { "x", "y", "z" } do
								if not fini(echelle[champ]) then
									table.insert(
										liste,
										string.format("%s t=%.3f : échelle %s", libelle, t, champ)
									)
								end
							end
						end
					end
				end
				for _, extreme in { BASE, table.unpack(EXTREMES) } do
					for _, style in STYLES do
						local p = avec({ style = style, duree = extreme.duree })
						for k, v in extreme do
							if k ~= "duree" then
								p[k] = v
							end
						end
						p.style = style
						examiner("m1", TEMPS_SECONDES, p, "m1 " .. style)
					end
					for _, allure in ALLURES do
						local p = avec({ allure = allure })
						for k, v in extreme do
							p[k] = v
						end
						p.allure = allure
						examiner("marche", TEMPS_CYCLES, p, "marche " .. allure)
						examiner("course", TEMPS_CYCLES, p, "course " .. allure)
					end
					for _, variante in VARIANTES_CONE do
						local p = avec({ variante = variante })
						for k, v in extreme do
							p[k] = v
						end
						p.variante = variante
						examiner("cone_prepare", TEMPS_SECONDES, p, "cone_prepare " .. variante)
						examiner("cone_frappe", TEMPS_SECONDES, p, "cone_frappe " .. variante)
					end
					for _, variante in VARIANTES_CHARGE do
						local p = avec({ variante = variante })
						for k, v in extreme do
							p[k] = v
						end
						p.variante = variante
						examiner("charge_prepare", TEMPS_SECONDES, p, "charge_prepare " .. variante)
						examiner("charge", TEMPS_SECONDES, p, "charge " .. variante)
						examiner("charge_fin", TEMPS_SECONDES, p, "charge_fin " .. variante)
					end
				end
				verifier(liste)
			end)
		end)

		describe("m1 selon le style", function()
			it("le geste revient au repos à la fin de sa durée", function()
				local liste = {}
				for _, style in STYLES do
					local p = avec({ style = style, duree = 0.5 })
					local pose, echelle = Generique.sample("m1", 0.5, p)
					local e = ecart(pose, { Racine = {} })
					if e > 1e-6 then
						table.insert(
							liste,
							string.format("%s : reste %.4f en fin de geste", style, e)
						)
					end
					if ecartEchelle(echelle, { x = 1, y = 1, z = 1 }) > 1e-6 then
						table.insert(liste, style .. " : échelle non revenue à 1")
					end
				end
				verifier(liste)
			end)

			it("au moins 8 gestes distincts sur un échantillon", function()
				local temps = { 0.1, 0.3, 0.5, 0.65, 0.8 }
				local vus = {}
				local nombre = 0
				for _, style in STYLES do
					local sig = signature("m1", avec({ style = style, duree = 0.5 }), temps)
					local nouveau = true
					for _, autre in vus do
						if ecartSignatures(sig, autre) < 0.02 then
							nouveau = false
							break
						end
					end
					if nouveau then
						nombre += 1
						table.insert(vus, sig)
					end
				end
				if nombre < 8 then
					error("seulement " .. nombre .. " gestes distincts sur 12", 0)
				end
			end)

			it("chaque style diffère du geste de base", function()
				local base = signature("m1", avec({ duree = 0.5 }), { 0.3, 0.5, 0.65 })
				for _, style in STYLES do
					local sig =
						signature("m1", avec({ style = style, duree = 0.5 }), { 0.3, 0.5, 0.65 })
					if ecartSignatures(sig, base) < 0.02 then
						error(style .. " ressemble au geste de base", 0)
					end
				end
			end)

			it("le coup tombe toujours à 0,65 d : la frappe culmine à cet instant", function()
				-- Le coup se lit à l'extrême de la frappe, à la même fraction de durée que le geste de base.
				-- Pour les gestes qui frappent vers l'avant (z négatif), le point le plus avant est à 0,65 d.
				local duree = 1
				for _, style in { "morsure", "piqure", "coup_poing", "lame", "crachat" } do
					local p = avec({ style = style, duree = duree })
					local meilleur, instant = math.huge, 0
					for i = 0, 100 do
						local t = i / 100
						local pose = Generique.sample("m1", t, p)
						local z = valeur(pose, "Racine", "z") + 0.5 * valeur(pose, "Racine", "rx")
						if z < meilleur then
							meilleur, instant = z, t
						end
					end
					if math.abs(instant - 0.65 * duree) > 0.05 then
						error(
							string.format("%s : frappe à t = %.2f, attendu 0,65", style, instant),
							0
						)
					end
				end
			end)
		end)

		describe("allures", function()
			it("chaque allure change la marche et la course", function()
				local liste = {}
				for _, anim in { "marche", "course" } do
					local base = signature(anim, avec({ allure = "standard" }), { 0.1, 0.4, 0.7 })
					for _, allure in ALLURES do
						if allure ~= "standard" then
							local sig =
								signature(anim, avec({ allure = allure }), { 0.1, 0.4, 0.7 })
							if ecartSignatures(sig, base) < 1e-3 then
								table.insert(
									liste,
									anim .. " " .. allure .. " identique au standard"
								)
							end
						end
					end
				end
				verifier(liste)
			end)

			it("toutes les allures se raccordent après un cycle", function()
				local liste = {}
				for _, allure in ALLURES do
					for _, anim in { "marche", "course" } do
						for _, extreme in EXTREMES do
							local p = avec(extreme)
							p.allure = allure
							local debut = Generique.sample(anim, 0, p)
							local fin = Generique.sample(anim, 1, p)
							local e, ou = ecart(debut, fin)
							if e > 1e-9 then
								table.insert(
									liste,
									string.format("%s %s : écart %.6f en %s", anim, allure, e, ou)
								)
							end
						end
					end
				end
				verifier(liste)
			end)
		end)

		describe("compétences selon la variante", function()
			it("chaque variante de cône diffère de la base", function()
				local liste = {}
				for _, anim in { "cone_prepare", "cone_frappe" } do
					local base = signature(anim, avec({ duree = 0.4 }), { 0.1, 0.25, 0.4 })
					for _, variante in VARIANTES_CONE do
						local sig = signature(
							anim,
							avec({ variante = variante, duree = 0.4 }),
							{ 0.1, 0.25, 0.4 }
						)
						-- Le tourbillon ne touche qu'à la frappe : sa préparation reste celle de base.
						local exempt = anim == "cone_prepare" and variante == "tourbillon"
						if not exempt and ecartSignatures(sig, base) < 1e-3 then
							table.insert(liste, anim .. " " .. variante .. " identique à la base")
						end
					end
				end
				verifier(liste)
			end)

			it("chaque variante de charge diffère de la base", function()
				local liste = {}
				for _, anim in { "charge_prepare", "charge", "charge_fin" } do
					local base = signature(anim, avec({}), { 0.05, 0.2, 0.4 })
					for _, variante in { "bond", "roulade", "plongeon" } do
						local sig =
							signature(anim, avec({ variante = variante }), { 0.05, 0.2, 0.4 })
						if ecartSignatures(sig, base) < 1e-3 then
							table.insert(liste, anim .. " " .. variante .. " identique à la base")
						end
					end
				end
				verifier(liste)
			end)

			it(
				"la charge reste bouclée après une période, quelle que soit la variante",
				function()
					local liste = {}
					for _, variante in { "bond", "plongeon" } do
						local p = avec({ variante = variante })
						local e, ou = ecart(
							Generique.sample("charge", 0.1, p),
							Generique.sample("charge", 0.1 + PERIODE_CHARGE, p)
						)
						if e > 1e-9 then
							table.insert(
								liste,
								string.format("charge %s : écart %.6f en %s", variante, e, ou)
							)
						end
					end
					verifier(liste)
				end
			)
		end)

		describe("sans champ optionnel", function()
			it("reproduit le comportement d'origine (valeurs de référence)", function()
				local cas = {
					{ "m1", 0.4, {}, { "Racine", "rx", -0.18920116618075794 } },
					{ "marche", 0.4, {}, { "Racine", "y", -0.010024781445608259 } },
					{ "marche", 0.4, {}, { "Racine", "rz", -0.076746042061834635 } },
					{ "course", 0.4, {}, { "Racine", "rx", -0.16994833721937705 } },
					{ "charge", 0.77, {}, { "Racine", "rx", -0.35069247335126463 } },
					{ "cone_prepare", 0.13, {}, { "Racine", "ry", -0.076279840000000002 } },
				}
				local liste = {}
				for _, c in cas do
					local anim, t, extra, attendu = c[1], c[2], c[3], c[4]
					local pose = Generique.sample(anim, t, avec(extra))
					local obtenu = valeur(pose, attendu[1], attendu[2])
					if math.abs(obtenu - attendu[3]) > 1e-9 then
						table.insert(
							liste,
							string.format(
								"%s t=%.2f %s.%s : %.12f au lieu de %.12f",
								anim,
								t,
								attendu[1],
								attendu[2],
								obtenu,
								attendu[3]
							)
						)
					end
				end
				verifier(liste)
			end)

			it("allure standard, allure absente et style inconnu donnent le même geste", function()
				local temps = { 0.1, 0.4, 0.7 }
				local nil_ = signature("marche", avec({}), temps)
				local standard = signature("marche", avec({ allure = "standard" }), temps)
				if ecartSignatures(nil_, standard) > 1e-12 then
					error("allure standard différente de l'absence d'allure", 0)
				end
				local inconnu = signature("m1", avec({ style = "inconnu", duree = 0.5 }), temps)
				local absent = signature("m1", avec({ duree = 0.5 }), temps)
				if ecartSignatures(inconnu, absent) > 1e-12 then
					error("style inconnu différent du geste de base", 0)
				end
			end)
		end)
	end)
end
