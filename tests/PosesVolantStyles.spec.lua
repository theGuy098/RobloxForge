--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Volant = Loader.load("logic", "monstres/poses/Volant")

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
local VARIANTES_CONE = {
	"balayage",
	"souffle",
	"jet",
	"cri",
	"onde",
	"attrape",
	"tourbillon",
	"rayon",
}
local VARIANTES_CHARGE = { "ruee", "bond", "roulade", "plongeon" }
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
local CYCLES = { marche = true, course = true }
local TEMPS = { 0, 0.07, 0.2, 0.33, 0.5, 0.65, 0.9, 1.4 }

-- Pas d'échantillonnage : 2 ms (cycles ou secondes), mêmes seuils que PosesVolantGenerique.
local PAS = 0.002
local SAUT_ANGLE = 0.2
local SAUT_POS = 0.02

local PARAMS = {
	{ amplitude = 1, posture = 1, phase = 0 },
	{ amplitude = 0.5, posture = 0.6, phase = 0.3, duree = 0.8 },
	{ amplitude = 1.8, posture = 1.4, phase = 0.9, duree = 0.25 },
}
local P1 = PARAMS[1]

local CHAMPS_POS = { "x", "y", "z" }
local CHAMPS_ANGLE = { "rx", "ry", "rz" }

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

-- Plus grand écart entre deux poses (et échelles), tous champs. Renvoie l'écart et sa description.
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

local function ecartTotal(pa, ea, pb, eb): (number, string)
	local e, ou = ecart(pa, pb)
	if ea ~= nil and eb ~= nil then
		for _, champ in CHAMPS_POS do
			local d = math.abs(ea[champ] - eb[champ])
			if d > e then
				e, ou = d, "échelle." .. champ
			end
		end
	end
	return e, ou
end

-- Vrai si toutes les valeurs de la pose et de l'échelle sont finies et raisonnables.
local function finis(pose, echelle): string?
	for nom, tr in pose do
		for _, champ in CHAMPS_POS do
			local v = tr[champ] or 0
			if v ~= v or math.abs(v) > 100 then
				return nom .. "." .. champ .. " = " .. tostring(v)
			end
		end
		for _, champ in CHAMPS_ANGLE do
			local v = tr[champ] or 0
			if v ~= v or math.abs(v) > 100 then
				return nom .. "." .. champ .. " = " .. tostring(v)
			end
		end
	end
	if echelle ~= nil then
		for _, champ in CHAMPS_POS do
			local v = echelle[champ]
			if v ~= v or math.abs(v) > 100 then
				return "échelle." .. champ .. " = " .. tostring(v)
			end
		end
	end
	return nil
end

-- Sauts entre images consécutives (2 ms), toutes articulations et l'échelle éventuelle.
local function sauts(anim, params, duree): { string }
	local liste = {}
	local n = math.floor(duree / PAS + 0.5)
	local avant = nil
	for i = 0, n do
		local t = i * PAS
		local pose, echelle = Volant.sample(anim, t, params)
		local probleme = finis(pose, echelle)
		if probleme then
			table.insert(liste, string.format("%s t=%.3f : non fini %s", anim, t, probleme))
		end
		if avant ~= nil then
			for joint in articulations(avant.pose, pose) do
				for _, champ in CHAMPS_POS do
					local d =
						math.abs(valeur(pose, joint, champ) - valeur(avant.pose, joint, champ))
					if d > SAUT_POS then
						table.insert(
							liste,
							string.format(
								"%s t=%.3f : saut %s.%s de %.3f",
								anim,
								t,
								joint,
								champ,
								d
							)
						)
					end
				end
				for _, champ in CHAMPS_ANGLE do
					local d =
						math.abs(valeur(pose, joint, champ) - valeur(avant.pose, joint, champ))
					if d > SAUT_ANGLE then
						table.insert(
							liste,
							string.format(
								"%s t=%.3f : saut %s.%s de %.3f rad",
								anim,
								t,
								joint,
								champ,
								d
							)
						)
					end
				end
			end
			if echelle ~= nil and avant.echelle ~= nil then
				for _, champ in CHAMPS_POS do
					local d = math.abs(echelle[champ] - avant.echelle[champ])
					if d > SAUT_POS then
						table.insert(
							liste,
							string.format("%s t=%.3f : saut échelle %s de %.3f", anim, t, champ, d)
						)
					end
				end
			end
		end
		avant = { pose = pose, echelle = echelle }
	end
	return liste
end

-- Copie des paramètres avec un champ de geste ajouté (style, allure ou variante).
local function avec(base, champ, nom)
	local p = {}
	for k, v in base do
		p[k] = v
	end
	p[champ] = nom
	return p
end

return function()
	describe("Poses Volant : styles, allures et variantes", function()
		describe("valeurs finies", function()
			it("toutes les combinaisons donnent des valeurs finies", function()
				local liste = {}
				local function tester(anim, params, libelle)
					for _, t in TEMPS do
						local tt = if CYCLES[anim] then t else t * 2
						local pose, echelle = Volant.sample(anim, tt, params)
						local probleme = finis(pose, echelle)
						if probleme then
							table.insert(
								liste,
								string.format("%s %s t=%.2f : %s", anim, libelle, tt, probleme)
							)
						end
					end
				end
				for _, p in PARAMS do
					for _, style in STYLES do
						tester("m1", avec(p, "style", style), style)
					end
					for _, allure in ALLURES do
						tester("marche", avec(p, "allure", allure), allure)
						tester("course", avec(p, "allure", allure), allure)
					end
					for _, variante in VARIANTES_CONE do
						tester("cone_prepare", avec(p, "variante", variante), variante)
						tester("cone_frappe", avec(p, "variante", variante), variante)
					end
					for _, variante in VARIANTES_CHARGE do
						tester("charge_prepare", avec(p, "variante", variante), variante)
						tester("charge", avec(p, "variante", variante), variante)
						tester("charge_fin", avec(p, "variante", variante), variante)
					end
				end
				verifier(liste)
			end)

			it("les animations sans geste restent finies", function()
				local liste = {}
				for _, anim in ANIMS do
					for _, t in TEMPS do
						local pose, echelle = Volant.sample(anim, t, P1)
						local probleme = finis(pose, echelle)
						if probleme then
							table.insert(liste, anim .. " : " .. probleme)
						end
					end
				end
				verifier(liste)
			end)
		end)

		describe("geste du m1", function()
			local D = 0.5

			it("au moins 8 gestes distincts parmi les styles", function()
				local signatures = {}
				for _, style in STYLES do
					local sig = {}
					for i = 0, 7 do
						local pose, echelle =
							Volant.sample("m1", D * i / 7, avec(P1, "style", style))
						table.insert(sig, { pose = pose, echelle = echelle })
					end
					table.insert(signatures, sig)
				end
				local distincts = {}
				for i, sig in signatures do
					local nouveau = true
					for _, j in distincts do
						local e = 0
						for k = 1, #sig do
							local ek = ecartTotal(
								sig[k].pose,
								sig[k].echelle,
								signatures[j][k].pose,
								signatures[j][k].echelle
							)
							e = math.max(e, ek)
						end
						if e < 0.01 then
							nouveau = false
							break
						end
					end
					if nouveau then
						table.insert(distincts, i)
					end
				end
				if #distincts < 8 then
					error("seulement " .. #distincts .. " gestes distincts", 0)
				end
			end)

			it("chaque style revient au repos à la fin de la durée", function()
				local liste = {}
				for _, style in STYLES do
					for _, p in PARAMS do
						local pose, echelle =
							Volant.sample("m1", p.duree or 0.5, avec(p, "style", style))
						local d = p.duree or 0.5
						local pose2, echelle2 =
							Volant.sample("m1", d + 0.3, avec(p, "style", style))
						-- Au-delà de la durée, le geste ne bouge plus.
						local e, ou = ecartTotal(pose, echelle, pose2, echelle2)
						if e > 1e-9 then
							table.insert(
								liste,
								style .. " : le geste bouge après sa durée en " .. ou
							)
						end
						for nom, tr in pose do
							for _, champ in CHAMPS_ANGLE do
								if
									math.abs(tr[champ] or 0) > 1e-9
									and nom ~= "Corps"
									and nom ~= "Racine"
								then
									table.insert(
										liste,
										style
											.. " : "
											.. nom
											.. "."
											.. champ
											.. " non nul à la fin"
									)
								end
							end
						end
						if echelle ~= nil then
							for _, champ in CHAMPS_POS do
								if math.abs(echelle[champ] - 1) > 1e-9 then
									table.insert(liste, style .. " : échelle non nulle à la fin")
								end
							end
						end
					end
				end
				verifier(liste)
			end)

			it("l'écrasement frappe au plus fort à 0,65 de la durée", function()
				local meilleur, instant = math.huge, 0
				for i = 0, 1000 do
					local t = D * i / 1000
					local pose = Volant.sample("m1", t, avec(P1, "style", "ecrasement"))
					local v = valeur(pose, "AileD", "rz")
					if v < meilleur then
						meilleur, instant = v, t
					end
				end
				if math.abs(instant - 0.65 * D) > 0.01 * D then
					error(string.format("frappe à t = %.3f, attendu %.3f", instant, 0.65 * D), 0)
				end
			end)

			it("les styles restent continus (2 ms)", function()
				local liste = {}
				for _, style in STYLES do
					for _, p in PARAMS do
						for _, l in sauts("m1", avec(p, "style", style), p.duree or 0.5) do
							table.insert(liste, style .. " " .. l)
						end
					end
				end
				verifier(liste)
			end)
		end)

		describe("allures de déplacement", function()
			it("continues et raccordées après un cycle", function()
				local liste = {}
				for _, allure in ALLURES do
					for _, p in PARAMS do
						for _, anim in { "marche", "course" } do
							local q = avec(p, "allure", allure)
							for _, l in sauts(anim, q, 1) do
								table.insert(liste, allure .. " " .. l)
							end
							local e, ou =
								ecart(Volant.sample(anim, 0, q), Volant.sample(anim, 1, q))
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

			it("standard et allure inconnue donnent le vol de base", function()
				for _, anim in { "marche", "course" } do
					for _, p in PARAMS do
						local base = Volant.sample(anim, 0.37, p)
						local std = Volant.sample(anim, 0.37, avec(p, "allure", "standard"))
						local inc = Volant.sample(anim, 0.37, avec(p, "allure", "n_importe_quoi"))
						local e1, ou1 = ecart(base, std)
						local e2, ou2 = ecart(base, inc)
						if e1 > 1e-12 or e2 > 1e-12 then
							error(anim .. " : " .. (e1 > 1e-12 and ou1 or ou2), 0)
						end
					end
				end
			end)

			it("glissant : ailes presque à plat", function()
				local max = 0
				for i = 0, 200 do
					local pose = Volant.sample("marche", i / 200, avec(P1, "allure", "glissant"))
					max = math.max(max, math.abs(valeur(pose, "AileD", "rz")))
				end
				if max > 0.1 then
					error("ailes trop levées en vol plané : " .. max, 0)
				end
			end)

			it("boiteux : aile gauche plus courte que la droite", function()
				local gauche, droite = 0, 0
				for i = 0, 200 do
					local pose = Volant.sample("marche", i / 200, avec(P1, "allure", "boiteux"))
					gauche = math.max(gauche, math.abs(valeur(pose, "AileG", "rz")))
					droite = math.max(droite, math.abs(valeur(pose, "AileD", "rz")))
				end
				if not (gauche < droite) then
					error(string.format("gauche %.3f, droite %.3f", gauche, droite), 0)
				end
			end)

			it("bondissant : deux battements par cycle de marche", function()
				local compte = 0
				local precedent = nil
				for i = 0, 400 do
					local v = valeur(
						Volant.sample("marche", i / 400, avec(P1, "allure", "bondissant")),
						"AileD",
						"rz"
					)
					if precedent ~= nil and (precedent - 0) * (v - 0) < 0 then
						compte += 1
					end
					precedent = v
				end
				if compte < 4 then
					error("passages par zéro : " .. compte, 0)
				end
			end)

			it("chaque allure change le battement", function()
				local liste = {}
				local ref = Volant.sample("marche", 0.2, P1)
				for _, allure in ALLURES do
					if allure ~= "standard" then
						local e =
							ecart(ref, Volant.sample("marche", 0.2, avec(P1, "allure", allure)))
						if e < 1e-6 then
							table.insert(liste, allure .. " identique au vol de base")
						end
					end
				end
				verifier(liste)
			end)
		end)

		describe("variantes de compétence", function()
			it("cône : une variante inconnue ou balayage donne le geste de base", function()
				for _, anim in { "cone_prepare", "cone_frappe" } do
					for _, t in { 0.1, 0.3 } do
						local base = Volant.sample(anim, t, P1)
						local bal = Volant.sample(anim, t, avec(P1, "variante", "balayage"))
						local inc = Volant.sample(anim, t, avec(P1, "variante", "n_importe_quoi"))
						local e1 = ecart(base, bal)
						local e2 = ecart(base, inc)
						if e1 > 1e-12 or e2 > 1e-12 then
							error(anim .. " : variante neutre modifie le geste", 0)
						end
					end
				end
			end)

			it("charge : ruée ou variante inconnue donne le geste de base", function()
				for _, anim in { "charge_prepare", "charge", "charge_fin" } do
					for _, t in { 0.1, 0.3 } do
						local base = Volant.sample(anim, t, P1)
						local ruee = Volant.sample(anim, t, avec(P1, "variante", "ruee"))
						local inc = Volant.sample(anim, t, avec(P1, "variante", "n_importe_quoi"))
						local e1 = ecart(base, ruee)
						local e2 = ecart(base, inc)
						if e1 > 1e-12 or e2 > 1e-12 then
							error(anim .. " : variante neutre modifie le geste", 0)
						end
					end
				end
			end)

			it("souffle : le corps gonfle pendant la préparation", function()
				local _, echelle =
					Volant.sample("cone_prepare", 0.5, avec(P1, "variante", "souffle"))
				if echelle == nil or echelle.y <= 1 then
					error("pas de gonflement à la fin de l'inspiration", 0)
				end
			end)

			it("rayon : le corps ne pivote pas", function()
				for _, anim in { "cone_prepare", "cone_frappe" } do
					for _, t in { 0.05, 0.2, 0.35 } do
						local pose = Volant.sample(anim, t, avec(P1, "variante", "rayon"))
						if math.abs(valeur(pose, "Corps", "ry")) > 1e-9 then
							error(anim .. " : Corps.ry = " .. valeur(pose, "Corps", "ry"), 0)
						end
					end
				end
			end)

			it("tourbillon : un tour complet de lacet sur la frappe", function()
				local dur = 0.4
				for _, t in { 0.1, 0.2, 0.4, 0.6 } do
					local sans = Volant.sample("cone_frappe", t, P1)
					local avec_t =
						Volant.sample("cone_frappe", t, avec(P1, "variante", "tourbillon"))
					local attendu = math.pi * 2 * math.min(t / dur, 1)
					local recu = valeur(avec_t, "Corps", "ry") - valeur(sans, "Corps", "ry")
					if math.abs(recu - attendu) > 1e-9 then
						error(
							string.format(
								"t=%.2f : lacet ajouté %.4f, attendu %.4f",
								t,
								recu,
								attendu
							),
							0
						)
					end
				end
			end)

			it("charge : bond et roulade restent raccordés après une période (bond)", function()
				local p = avec(P1, "variante", "bond")
				local e, ou = ecart(Volant.sample("charge", 0, p), Volant.sample("charge", 0.5, p))
				if e > 1e-9 then
					error("bond : écart " .. e .. " en " .. ou, 0)
				end
			end)

			it("charge : plongeon pique vers l'avant", function()
				local pose = Volant.sample("charge", 0.1, avec(P1, "variante", "plongeon"))
				if not (valeur(pose, "Corps", "rx") < -0.2) then
					error("le corps ne pique pas : rx = " .. valeur(pose, "Corps", "rx"), 0)
				end
			end)

			it("variantes de cône et de charge : continues (2 ms)", function()
				local liste = {}
				for _, variante in VARIANTES_CONE do
					for _, anim in { "cone_prepare", "cone_frappe" } do
						for _, p in PARAMS do
							for _, l in sauts(anim, avec(p, "variante", variante), p.duree or 0.4) do
								table.insert(liste, variante .. " " .. l)
							end
						end
					end
				end
				for _, variante in VARIANTES_CHARGE do
					for _, anim in { "charge_prepare", "charge_fin" } do
						for _, p in PARAMS do
							for _, l in sauts(anim, avec(p, "variante", variante), 0.8) do
								table.insert(liste, variante .. " " .. l)
							end
						end
					end
				end
				verifier(liste)
			end)
		end)

		describe("sans champ", function()
			it("nil, style inconnu : même pose que sans geste pour le m1", function()
				for _, p in PARAMS do
					for _, t in { 0.1, 0.3, 0.5 } do
						local nul = Volant.sample("m1", t, p)
						local inc = Volant.sample("m1", t, avec(p, "style", "n_importe_quoi"))
						local e = ecart(nul, inc)
						if e > 1e-12 then
							error("m1 : style inconnu modifie le geste", 0)
						end
					end
				end
			end)

			it("les autres animations ignorent les champs de geste inconnus", function()
				for _, anim in ANIMS do
					local nul = Volant.sample(anim, 0.3, P1)
					local inc = Volant.sample(anim, 0.3, {
						amplitude = 1,
						posture = 1,
						phase = 0,
						style = "x",
						allure = "x",
						variante = "x",
					})
					local e = ecartTotal(nul, nil, inc, nil)
					if e > 1e-12 then
						error(anim .. " : les champs inconnus modifient le geste", 0)
					end
				end
			end)
		end)
	end)
end
