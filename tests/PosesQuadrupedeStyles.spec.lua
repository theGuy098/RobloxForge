--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Quadrupede = Loader.load("logic", "monstres/poses/Quadrupede")

local TAU = math.pi * 2

-- Pas d'échantillonnage : 2 ms (cycles ou secondes), comme les autres specs de poses.
local PAS = 0.002
local SAUT_ANGLE = 0.2
local SAUT_POS = 0.02
local CHAMPS_POS = { "x", "y", "z" }
local CHAMPS_ANGLE = { "rx", "ry", "rz" }
local CHAMPS = { "x", "y", "z", "rx", "ry", "rz" }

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
local TEMPS = { 0, 0.05, 0.2, 0.35, 0.5, 0.65, 0.8, 1, 1.7, 2.9 }

local PARAMS = {
	{ amplitude = 1, posture = 1, phase = 0 },
	{ amplitude = 0.5, posture = 0.6, phase = 0.3, duree = 0.8 },
	{ amplitude = 1.8, posture = 1.4, phase = 0.9, duree = 0.25 },
	{ amplitude = 1.1, posture = -0.08, phase = 0.5 },
}
local P1 = PARAMS[1]

-- Couples (animation, variante) : compétences du cône et de la charge.
local VARIANTES = {}
for _, variante in { "balayage", "souffle", "jet", "cri", "onde", "attrape", "tourbillon", "rayon" } do
	table.insert(VARIANTES, { "cone_prepare", variante })
	table.insert(VARIANTES, { "cone_frappe", variante })
end
for _, variante in { "ruee", "bond", "roulade", "plongeon" } do
	for _, anim in { "charge_prepare", "charge", "charge_fin" } do
		table.insert(VARIANTES, { anim, variante })
	end
end

-- Empreinte de la version d'origine (sans style, allure ni variante) : somme pondérée de toutes les
-- articulations et échelles sur une grille, plus les foulées. Doit rester identique.
local EMPREINTE_ORIGINE = 1004.908623789439

local function avec(base, extra)
	local copie = {}
	for cle, valeur in base do
		copie[cle] = valeur
	end
	for cle, valeur in extra do
		copie[cle] = valeur
	end
	return copie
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

-- Plus grand écart entre deux poses, sur tous les champs. Renvoie l'écart et sa description.
local function ecart(a, b): (number, string)
	local pire, ou = 0, ""
	for nom in articulations(a, b) do
		for _, champ in CHAMPS_POS do
			local d = math.abs(valeur(a, nom, champ) - valeur(b, nom, champ))
			if d > pire then
				pire, ou = d, nom .. "." .. champ
			end
		end
		for _, champ in CHAMPS_ANGLE do
			local d = math.abs(valeur(a, nom, champ) - valeur(b, nom, champ))
			if d > pire then
				pire, ou = d, nom .. "." .. champ
			end
		end
	end
	return pire, ou
end

-- Première valeur non finie (NaN, infinie ou aberrante) de la pose ou de l'échelle, sinon nil.
local function non_fini(pose, echelle): string?
	for nom, tr in pose do
		for _, champ in CHAMPS do
			local v = tr[champ]
			if v ~= nil and (v ~= v or math.abs(v) > 1000) then
				return nom .. "." .. champ
			end
		end
	end
	if echelle ~= nil then
		for _, champ in CHAMPS_POS do
			local v = echelle[champ]
			if v ~= v or math.abs(v) > 1000 then
				return "échelle." .. champ
			end
		end
	end
	return nil
end

-- Sauts entre images consécutives (2 ms) sur une durée donnée.
local function sauts(nom, anim, p, duree): { string }
	local liste = {}
	local avant = nil
	for i = 0, math.floor(duree / PAS + 0.5) do
		local pose = Quadrupede.sample(anim, i * PAS, p)
		if avant ~= nil then
			for joint in articulations(avant, pose) do
				for _, champ in CHAMPS_POS do
					if
						math.abs(valeur(pose, joint, champ) - valeur(avant, joint, champ))
						> SAUT_POS
					then
						table.insert(
							liste,
							string.format(
								"%s %s t=%.3f : saut %s.%s",
								nom,
								anim,
								i * PAS,
								joint,
								champ
							)
						)
					end
				end
				for _, champ in CHAMPS_ANGLE do
					if
						math.abs(valeur(pose, joint, champ) - valeur(avant, joint, champ))
						> SAUT_ANGLE
					then
						table.insert(
							liste,
							string.format(
								"%s %s t=%.3f : saut %s.%s",
								nom,
								anim,
								i * PAS,
								joint,
								champ
							)
						)
					end
				end
			end
		end
		avant = pose
	end
	return liste
end

-- Somme de contrôle de la version sans champ optionnel (voir EMPREINTE_ORIGINE).
local function empreinte(): number
	local total = 0
	for _, anim in ANIMS do
		for _, p in PARAMS do
			for i = 0, 100 do
				local pose, echelle = Quadrupede.sample(anim, i * 0.03, p)
				for _, tr in pose do
					total += (tr.x or 0) + 2 * (tr.y or 0) + 3 * (tr.z or 0) + 5 * (tr.rx or 0) + 7 * (tr.ry or 0) + 11 * (tr.rz or 0)
				end
				if echelle then
					total += echelle.x + 2 * echelle.y + 3 * echelle.z
				end
			end
		end
	end
	for _, anim in { "marche", "course" } do
		for _, h in { 1, 2.5 } do
			total += Quadrupede.foulee(anim, h)
		end
	end
	return total
end

return function()
	describe("Quadrupede : styles, allures et variantes", function()
		describe("valeurs", function()
			it("finies pour tous les styles, allures et variantes", function()
				local liste = {}
				local function tester(nom, anim, p, t)
					local pose, echelle = Quadrupede.sample(anim, t, p)
					local probleme = non_fini(pose, echelle)
					if probleme then
						table.insert(
							liste,
							string.format("%s %s t=%.2f : %s", nom, anim, t, probleme)
						)
					end
				end
				for _, p in PARAMS do
					for _, style in STYLES do
						for _, t in TEMPS do
							tester(style, "m1", avec(p, { style = style }), t)
						end
					end
					for _, allure in ALLURES do
						for _, anim in { "marche", "course" } do
							for _, t in TEMPS do
								tester(allure, anim, avec(p, { allure = allure }), t)
							end
						end
					end
					for _, v in VARIANTES do
						for _, t in TEMPS do
							tester(v[2], v[1], avec(p, { variante = v[2] }), t)
						end
					end
				end
				verifier(liste)
			end)
		end)

		describe("gestes du m1", function()
			it("chaque style donne un geste distinct des autres", function()
				local liste = {}
				local temps = { 0.15, 0.3, 0.45, 0.5, 0.6, 0.8 }
				for i = 1, #STYLES do
					for j = i + 1, #STYLES do
						local pire = 0
						for _, t in temps do
							local a = Quadrupede.sample(
								"m1",
								t,
								avec(P1, { style = STYLES[i], duree = 1 })
							)
							local b = Quadrupede.sample(
								"m1",
								t,
								avec(P1, { style = STYLES[j], duree = 1 })
							)
							local d = ecart(a, b)
							if d > pire then
								pire = d
							end
						end
						if pire < 0.05 then
							table.insert(
								liste,
								string.format("%s et %s : écart %.3f", STYLES[i], STYLES[j], pire)
							)
						end
					end
				end
				verifier(liste)
			end)

			it("chaque geste part et revient à la pose de repos", function()
				local liste = {}
				for _, style in STYLES do
					local p = avec(P1, { style = style, duree = 1 })
					local e, ou =
						ecart(Quadrupede.sample("m1", 0, p), Quadrupede.sample("m1", 1, p))
					if e > 1e-9 then
						table.insert(
							liste,
							string.format("%s : retour au repos raté en %s", style, ou)
						)
					end
				end
				verifier(liste)
			end)

			it("crachat : le corps gonfle puis reprend sa taille", function()
				local p = avec(P1, { style = "crachat", duree = 1 })
				local _, gonfle = Quadrupede.sample("m1", 0.2, p)
				local _, fin = Quadrupede.sample("m1", 1, p)
				if gonfle == nil or gonfle.y < 1.02 then
					error("pas de gonflement au milieu du geste", 0)
				end
				if fin ~= nil and math.abs(fin.y - 1) > 1e-9 then
					error("l'échelle ne revient pas à 1 en fin de geste", 0)
				end
			end)
		end)

		describe("allures", function()
			it("chaque allure change la marche et la course", function()
				local liste = {}
				for _, allure in ALLURES do
					if allure ~= "standard" then
						for _, anim in { "marche", "course" } do
							local pire = 0
							for i = 0, 100 do
								local t = i / 100
								local d = ecart(
									Quadrupede.sample(anim, t, avec(P1, { allure = allure })),
									Quadrupede.sample(anim, t, P1)
								)
								if d > pire then
									pire = d
								end
							end
							if pire < 0.01 then
								table.insert(
									liste,
									string.format("%s %s : écart %.4f", allure, anim, pire)
								)
							end
						end
					end
				end
				verifier(liste)
			end)

			it("le cycle se referme après une période", function()
				local liste = {}
				for _, allure in ALLURES do
					for _, anim in { "marche", "course" } do
						for _, p in PARAMS do
							local q = avec(p, { allure = allure })
							local e, ou =
								ecart(Quadrupede.sample(anim, 0, q), Quadrupede.sample(anim, 1, q))
							if e > 1e-9 then
								table.insert(
									liste,
									string.format("%s %s : écart %.6f en %s", allure, anim, e, ou)
								)
							end
						end
					end
				end
				verifier(liste)
			end)

			it("pas de saut entre deux images", function()
				local liste = {}
				for _, allure in ALLURES do
					for _, anim in { "marche", "course" } do
						for _, l in sauts(allure, anim, avec(P1, { allure = allure }), 1) do
							table.insert(liste, l)
						end
					end
				end
				verifier(liste)
			end)

			it(
				"standard, allure inconnue, style inconnu et variante inconnue : identiques à nil",
				function()
					local liste = {}
					local cas = {
						{ "marche", avec(P1, { allure = "standard" }) },
						{ "marche", avec(P1, { allure = "inconnue" }) },
						{ "course", avec(P1, { allure = "standard" }) },
						{ "m1", avec(P1, { style = "inconnu" }) },
						{ "cone_frappe", avec(P1, { variante = "inconnue" }) },
						{ "charge", avec(P1, { variante = "inconnue" }) },
					}
					for _, cas_ in cas do
						local anim, p = cas_[1], cas_[2]
						for _, t in TEMPS do
							local e, ou =
								ecart(Quadrupede.sample(anim, t, p), Quadrupede.sample(anim, t, P1))
							if e > 1e-9 then
								table.insert(
									liste,
									string.format("%s t=%.2f : écart %.6f en %s", anim, t, e, ou)
								)
							end
						end
					end
					verifier(liste)
				end
			)
		end)

		describe("variantes", function()
			it("tourbillon : le lacet fait un tour complet pendant la préparation", function()
				local p = avec(P1, { variante = "tourbillon", duree = 1 })
				local debut = Quadrupede.sample("cone_prepare", 0, p)
				local milieu = Quadrupede.sample("cone_prepare", 0.5, p)
				local fin = Quadrupede.sample("cone_prepare", 1, p)
				if math.abs(valeur(debut, "Racine", "ry")) > 1e-9 then
					error("le lacet ne part pas de 0", 0)
				end
				if math.abs(valeur(milieu, "Racine", "ry") - TAU / 2) > 1e-9 then
					error("le lacet n'est pas à mi-tour à mi-préparation", 0)
				end
				if math.abs(valeur(fin, "Racine", "ry") - TAU) > 1e-9 then
					error("le lacet ne fait pas un tour complet", 0)
				end
			end)

			it("roulade : le corps tourne en continu sur le tangage", function()
				local p = avec(P1, { variante = "roulade" })
				local debut = Quadrupede.sample("charge", 0, p)
				local fin = Quadrupede.sample("charge", 0.5, p)
				local tour = valeur(fin, "Racine", "rx") - valeur(debut, "Racine", "rx")
				if math.abs(tour - TAU * 0.4) > 1e-6 then
					error(
						string.format("tour de %.4f rad sur 0,5 s, attendu %.4f", tour, TAU * 0.4),
						0
					)
				end
			end)

			it("continuité des gestes du m1 sur un geste entier", function()
				local liste = {}
				for _, style in STYLES do
					for _, l in sauts(style, "m1", avec(P1, { style = style, duree = 1 }), 1.2) do
						table.insert(liste, l)
					end
				end
				verifier(liste)
			end)

			it("continuité des compétences du cône et de la charge", function()
				local liste = {}
				for _, v in VARIANTES do
					for _, l in sauts(v[2], v[1], avec(P1, { variante = v[2] }), 1.5) do
						table.insert(liste, l)
					end
				end
				verifier(liste)
			end)
		end)

		describe("sans champ optionnel", function()
			it("comportement identique à la version d'origine", function()
				local e = empreinte()
				if math.abs(e - EMPREINTE_ORIGINE) > 1e-6 then
					error(string.format("empreinte %.9f, attendue %.9f", e, EMPREINTE_ORIGINE), 0)
				end
			end)
		end)
	end)
end
