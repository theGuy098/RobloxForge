--!nocheck
local Loader = (require :: any)(
	if game ~= nil then (script :: any).Parent.support.Loader else "./support/Loader"
)
local Volant = Loader.load("logic", "monstres/poses/Volant")
local Generique = Loader.load("logic", "monstres/poses/Generique")
local Poses = Loader.load("logic", "monstres/Poses")
local Performance = Loader.load("data", "monstres/performance")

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
local PERIODE_CHARGE = 0.5

-- Pas d'échantillonnage : 2 ms (cycles ou secondes). Un saut réel fait plusieurs dixièmes de radian
-- ou plusieurs centièmes de hauteur en 2 ms ; les pentes légitimes restent très en dessous.
local PAS = 0.002
local SAUT_ANGLE = 0.2
local SAUT_POS = 0.02

local PARAMS = {
	{ amplitude = 1, posture = 1, phase = 0 },
	{ amplitude = 0.5, posture = 0.6, phase = 0.3, duree = 0.8 },
	{ amplitude = 1.8, posture = 1.4, phase = 0.9, duree = 0.25 },
}
-- Extrêmes pour la lourdeur et l'enfoncement du corps.
local EXTREMES = {
	{ amplitude = 0.3, posture = 0.5, phase = 0.5 },
	{ amplitude = 2, posture = 1.5, phase = 0 },
}

local CHAMPS_POS = { "x", "y", "z" }
local CHAMPS_ANGLE = { "rx", "ry", "rz" }
local P1 = PARAMS[1]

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

-- Sauts entre images consécutives (2 ms), toutes articulations et l'écrasement éventuel.
local function sauts(module, nom, anim, params): { string }
	local liste = {}
	local duree = CYCLES[anim] and 1 or 3
	local n = math.floor(duree / PAS + 0.5)
	local avant = nil
	for i = 0, n do
		local t = i * PAS
		local pose, echelle = module.sample(anim, t, params)
		for joint in pose do
			for _, champ in CHAMPS_POS do
				local v = valeur(pose, joint, champ)
				if v ~= v or math.abs(v) > 1000 then
					table.insert(
						liste,
						string.format("%s %s t=%.3f : %s non fini", nom, anim, t, joint)
					)
				end
			end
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
								"%s %s t=%.3f : saut %s.%s de %.3f",
								nom,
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
								"%s %s t=%.3f : saut %s.%s de %.3f rad",
								nom,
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
							string.format(
								"%s %s t=%.3f : saut échelle %s de %.3f",
								nom,
								anim,
								t,
								champ,
								d
							)
						)
					end
				end
			end
		end
		avant = { pose = pose, echelle = echelle }
	end
	return liste
end

return function()
	describe("Poses Volant et Generique", function()
		describe("continuité", function()
			it("aucun saut entre deux images : Volant", function()
				local liste = {}
				for _, anim in ANIMS do
					for _, p in PARAMS do
						for _, l in sauts(Volant, "Volant", anim, p) do
							table.insert(liste, l)
						end
					end
				end
				verifier(liste)
			end)

			it("aucun saut entre deux images : Generique", function()
				local liste = {}
				for _, anim in ANIMS do
					for _, p in PARAMS do
						for _, l in sauts(Generique, "Generique", anim, p) do
							table.insert(liste, l)
						end
					end
				end
				verifier(liste)
			end)
		end)

		describe("raccord des boucles", function()
			it("marche et course se raccordent après un cycle", function()
				local liste = {}
				for _, module in { Volant, Generique } do
					for _, anim in { "marche", "course" } do
						for _, p in PARAMS do
							local debut = module.sample(anim, 0, p)
							local fin = module.sample(anim, 1, p)
							local e, ou = ecart(debut, fin)
							if e > 1e-9 then
								table.insert(
									liste,
									string.format(
										"%s %s : écart %.6f en %s",
										tostring(module == Volant and "Volant" or "Generique"),
										anim,
										e,
										ou
									)
								)
							end
						end
					end
				end
				verifier(liste)
			end)

			it("la charge se raccorde après une période", function()
				local liste = {}
				for _, module in { Volant, Generique } do
					for _, p in PARAMS do
						local e, ou = ecart(
							module.sample("charge", 0, p),
							module.sample("charge", PERIODE_CHARGE, p)
						)
						if e > 1e-9 then
							table.insert(liste, string.format("charge : écart %.6f en %s", e, ou))
						end
					end
				end
				verifier(liste)
			end)
		end)

		describe("foulée", function()
			it("positive pour marche, course et charge", function()
				for _, module in { Volant, Generique } do
					for _, anim in { "marche", "course", "charge" } do
						if not (module.foulee(anim, 1) > 0 and module.foulee(anim, 2.5) > 0) then
							error("foulée nulle pour " .. anim, 0)
						end
					end
				end
			end)

			it("nulle pour le repos", function()
				if Volant.foulee("repos", 1) ~= 0 or Generique.foulee("repos", 1) ~= 0 then
					error("le repos ne doit pas déplacer le monstre", 0)
				end
			end)
		end)

		describe("Generique", function()
			it("tout le mouvement est porté par Racine", function()
				local liste = {}
				for _, anim in ANIMS do
					for _, p in PARAMS do
						local pose = Generique.sample(anim, 0.3, p)
						for joint in pose do
							if joint ~= "Racine" then
								table.insert(liste, anim .. " : articulation " .. joint)
							end
						end
					end
				end
				verifier(liste)
			end)

			it("marche : pas de translation verticale de plus de 6 %", function()
				local liste = {}
				local tous = {}
				for _, p in PARAMS do
					table.insert(tous, p)
				end
				for _, p in EXTREMES do
					table.insert(tous, p)
				end
				for _, p in tous do
					local bas, haut = math.huge, -math.huge
					for i = 0, 500 do
						local y = valeur(Generique.sample("marche", i / 500, p), "Racine", "y")
						bas = math.min(bas, y)
						haut = math.max(haut, y)
						if math.abs(y) > 0.06 then
							table.insert(liste, string.format("|y| = %.4f à c=%.3f", y, i / 500))
						end
					end
					if haut - bas > 0.06 then
						table.insert(liste, string.format("amplitude verticale %.4f", haut - bas))
					end
				end
				verifier(liste)
			end)

			it("mort : bascule sur le côté puis reste au sol", function()
				if not (valeur(Generique.sample("mort", 1, P1), "Racine", "rz") > 1) then
					error("la bascule n'atteint pas un côté", 0)
				end
				local e, ou =
					ecart(Generique.sample("mort", 3, P1), Generique.sample("mort", 6, P1))
				if e > 1e-9 then
					error("la pose de mort n'est pas tenue : " .. ou, 0)
				end
			end)

			it("m1 : écrase le corps à l'impact puis revient au repos", function()
				local _, echelle = Generique.sample("m1", 0.325, P1)
				if echelle == nil or echelle.y > 0.85 then
					error("pas d'écrasement à l'impact", 0)
				end
				local pose = Generique.sample("m1", 0.5, P1)
				if math.abs(valeur(pose, "Racine", "rx")) > 1e-9 then
					error("le m1 ne revient pas au repos", 0)
				end
			end)
		end)

		describe("Volant", function()
			it("le corps monte à chaque battement", function()
				local haut = Volant.sample("marche", 0.35, P1).Corps.y or 0
				local bas = Volant.sample("marche", 0.85, P1).Corps.y or 0
				if haut <= 0.02 then
					error("le corps ne monte pas au battement : y = " .. haut, 0)
				end
				if bas >= 0.005 then
					error("le corps ne redescend pas : y = " .. bas, 0)
				end
			end)

			it("Racine et Corps portent le même battement", function()
				for _, c in { 0, 0.2, 0.35, 0.7 } do
					local pose = Volant.sample("marche", c, P1)
					if pose.Racine.y ~= pose.Corps.y then
						error("Racine.y ≠ Corps.y à c = " .. c, 0)
					end
				end
			end)

			it("aile haute en haut du battement, basse en bas", function()
				local haut = valeur(Volant.sample("marche", 0, P1), "AileD", "rz")
				local bas = valeur(Volant.sample("marche", 0.35, P1), "AileD", "rz")
				if math.abs(haut - 0.85) > 1e-9 or math.abs(bas + 0.85) > 1e-9 then
					error(string.format("ailes : haut %.4f, bas %.4f", haut, bas), 0)
				end
			end)

			it("course et charge : deux battements par cycle", function()
				local e1, ou1 =
					ecart(Volant.sample("course", 0, P1), Volant.sample("course", 0.5, P1))
				if e1 > 1e-9 then
					error("course : écart " .. e1 .. " en " .. ou1, 0)
				end
				local e2, ou2 = ecart(
					Volant.sample("charge", 0, P1),
					Volant.sample("charge", PERIODE_CHARGE / 2, P1)
				)
				if e2 > 1e-9 then
					error("charge : écart " .. e2 .. " en " .. ou2, 0)
				end
			end)

			it("course et charge : corps penché vers l'avant", function()
				if not (valeur(Volant.sample("course", 0, P1), "Racine", "rx") < 0) then
					error("la course ne penche pas le corps vers l'avant", 0)
				end
				if not (valeur(Volant.sample("charge", 0, P1), "Racine", "rx") < 0) then
					error("la charge ne penche pas le corps vers l'avant", 0)
				end
			end)

			it("mort : tient la pose finale", function()
				local e, ou = ecart(Volant.sample("mort", 3, P1), Volant.sample("mort", 5, P1))
				if e > 1e-9 then
					error("la pose de mort n'est pas tenue : " .. ou, 0)
				end
			end)
		end)
	end)

	describe("Poses : calcul et choix de l'animation", function()
		local MORPHOTYPES = { "Quadrupede", "Amorphe", "Flottant", "Volant", "Bipede" }
		local function entree(surcharge)
			local e = {
				etat = "idle",
				depuisEtat = 0,
				horloge = 1,
				cycles = 0.3,
				vitesse = 0,
			}
			for k, v in surcharge or {} do
				e[k] = v
			end
			return e
		end
		local function attaque(genre, depuis)
			return { genre = genre, depuis = depuis, preparation = 0.6, duree = 1.5, numero = 7 }
		end
		local function egal(a, b, message)
			if a ~= b then
				error(message .. " : attendu " .. tostring(b) .. ", obtenu " .. tostring(a), 0)
			end
		end

		it("compute : toutes les animations, tous les morphotypes, sans erreur", function()
			for _, morphotype in MORPHOTYPES do
				for _, anim in ANIMS do
					local t = if CYCLES[anim] then 0.4 else 0.2
					local pose = Poses.compute(morphotype, anim, t, P1)
					if type(pose) ~= "table" then
						error(morphotype .. " " .. anim .. " : pas de pose", 0)
					end
				end
			end
		end)

		it("compute : une animation inconnue ou un temps négatif donnent le repos", function()
			for _, morphotype in MORPHOTYPES do
				local inconnue = Poses.compute(morphotype, "n_importe_quoi", 0.5, P1)
				local repos = Poses.compute(morphotype, "repos", 0.5, P1)
				local negatif = Poses.compute(morphotype, "repos", -2, P1)
				local zero = Poses.compute(morphotype, "repos", 0, P1)
				local e1, ou1 = ecart(inconnue, repos)
				local e2, ou2 = ecart(negatif, zero)
				if e1 > 1e-9 or e2 > 1e-9 then
					error(morphotype .. " : " .. (e1 > 1e-9 and ou1 or ou2), 0)
				end
			end
		end)

		it("choisir : mort, étourdissement et coup reçu passent avant le reste", function()
			for _, morphotype in MORPHOTYPES do
				local mort = Poses.choisir(
					morphotype,
					entree({ mort = 0.3, etat = "stunned", attaque = attaque("m1", 0.1) })
				)
				egal(mort.anim, "mort", morphotype)
				egal(mort.duree, Performance.mort, morphotype .. " durée de la mort")
				local etourdi = Poses.choisir(
					morphotype,
					entree({ etat = "stunned", attaque = attaque("m1", 0.1) })
				)
				egal(etourdi.anim, "etourdi", morphotype)
				local reaction = Poses.choisir(
					morphotype,
					entree({ reaction = { depuis = 0.1, numero = 3 }, attaque = attaque("m1", 0.1) })
				)
				egal(reaction.anim, "reaction", morphotype)
				egal(reaction.bref, true, morphotype .. " fondu court")
				local fini = Poses.choisir(
					morphotype,
					entree({ reaction = { depuis = Performance.reaction + 0.01, numero = 3 } })
				)
				egal(fini.anim, "repos", morphotype .. " réaction terminée")
			end
		end)

		it("choisir : déplacement selon l'état serveur et la vitesse mesurée", function()
			egal(
				Poses.choisir("Bipede", entree({ etat = "walk", vitesse = 3 })).anim,
				"marche",
				"walk"
			)
			egal(
				Poses.choisir("Bipede", entree({ etat = "run", vitesse = 9 })).anim,
				"course",
				"run"
			)
			egal(
				Poses.choisir("Bipede", entree({ etat = "walk", vitesse = 0 })).anim,
				"repos",
				"walk immobile"
			)
			egal(Poses.choisir("Bipede", entree({ etat = "recover" })).anim, "repos", "recover")
			local marche =
				Poses.choisir("Bipede", entree({ etat = "walk", vitesse = 3, cycles = 2.4 }))
			egal(marche.t, 2.4, "la marche reçoit des cycles")
		end)

		it("choisir : phases d'une charge et d'un cône", function()
			local prep = Poses.choisir("Bipede", entree({ attaque = attaque("charge", 0.2) }))
			egal(prep.anim, "charge_prepare", "préparation de charge")
			egal(prep.duree, 0.6, "durée de la préparation")
			local course =
				Poses.choisir("Bipede", entree({ etat = "run", attaque = attaque("charge", 0.9) }))
			egal(course.anim, "charge", "charge")
			if math.abs(course.t - 0.3) > 1e-9 then
				error("la charge démarre à la fin de la préparation : t = " .. course.t, 0)
			end
			local fin = Poses.choisir(
				"Bipede",
				entree({ etat = "recover", depuisEtat = 0.2, attaque = attaque("charge", 1.2) })
			)
			egal(fin.anim, "charge_fin", "fin de charge")
			egal(fin.t, 0.2, "charge_fin depuis le début de la récupération")
			egal(
				Poses.choisir("Bipede", entree({ attaque = attaque("cone", 0.1) })).anim,
				"cone_prepare",
				"préparation de cône"
			)
			egal(
				Poses.choisir("Bipede", entree({ attaque = attaque("cone", 0.8) })).anim,
				"cone_frappe",
				"frappe de cône"
			)
		end)

		it("choisir : le coup de m1 tombe à la fin de la préparation du serveur", function()
			for _, morphotype in MORPHOTYPES do
				local duree, coup, fin = Poses.decoupeM1(morphotype, 0.6, 1.5)
				local retard = math.max(0, 0.6 - coup)
				local choix = Poses.choisir(
					morphotype,
					entree({ attaque = attaque("m1", retard + coup * 0.5) })
				)
				egal(choix.anim, "m1", morphotype)
				egal(choix.duree, duree, morphotype .. " durée passée au module")
				if coup <= 0.6 then
					if math.abs(choix.t - coup * 0.5) > 1e-9 then
						error(morphotype .. " : t = " .. choix.t, 0)
					end
				else
					-- Coup après la préparation du serveur : la préparation du geste est accélérée (Poses.instantM1)
					-- pour que le coup tombe quand le serveur frappe, à 0,6 s.
					local impact =
						Poses.choisir(morphotype, entree({ attaque = attaque("m1", 0.6) }))
					if math.abs(impact.t - coup) > 1e-9 then
						error(
							morphotype .. " : impact à t = " .. impact.t .. " au lieu de " .. coup,
							0
						)
					end
				end
				-- Geste fini : retour à l'état continu.
				local apres = Poses.choisir(
					morphotype,
					entree({ attaque = attaque("m1", retard + fin + 0.01) })
				)
				if apres.anim == "m1" and retard + fin + 0.01 < 1.5 then
					error(morphotype .. " : le geste ne s'arrête pas", 0)
				end
			end
		end)

		it("choisir : attaque terminée, retour au repos", function()
			local choix = Poses.choisir("Bipede", entree({ attaque = attaque("charge", 1.5) }))
			egal(choix.anim, "repos", "attaque finie")
		end)
	end)
end
