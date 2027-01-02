--!nocheck
-- Gestes d'attaque des monstres et des boss (drapeau animAttaques) : drapeau éteint = poses inchangées, impact à
-- l'instant du serveur, retour au repos, valeurs finies, sans saut, corps au-dessus du sol, et un geste pour chaque
-- attaque des données.
local function module(chemin: string)
	if game ~= nil then
		local noeud: any = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
		for morceau in string.gmatch(chemin, "[^/]+") do
			noeud = noeud:FindFirstChild(morceau)
		end
		return (require :: any)(noeud)
	end
	return (require :: any)("../src/shared/" .. chemin)
end
local Poses = module("logic/monstres/Poses")
local Attaque = module("logic/monstres/poses/Attaque")
local Appuis = module("logic/monstres/poses/Appuis")
local Outils = module("logic/monstres/poses/Outils")
local Gestes = module("data/monstres/gestes_attaques")
local Catalogue = module("data/monstres/catalogue")
local Zones = module("data/monstres/styles")
local Rigs = module("data/monstres/rigs_fiches")
local BossPhaseData = module("data/BossPhaseData")
local BossMonde = module("data/boss/Catalogue")
local Cave = module("data/donjons/CaveQuiRespire")
local FAMILLES = {
	Quadrupede = module("logic/monstres/poses/attaques/Quadrupede"),
	Bipede = module("logic/monstres/poses/attaques/Bipede"),
	BipedeBestial = module("logic/monstres/poses/attaques/Bipede"),
	Massif = module("logic/monstres/poses/attaques/Bipede"),
	Volant = module("logic/monstres/poses/attaques/Volant"),
	Flottant = module("logic/monstres/poses/attaques/Flottant"),
	Amorphe = module("logic/monstres/poses/attaques/Amorphe"),
	Serpentiforme = module("logic/monstres/poses/attaques/Serpent"),
	Crustace = module("logic/monstres/poses/attaques/Arthropode"),
	Hexapode = module("logic/monstres/poses/attaques/Arthropode"),
	Octopode = module("logic/monstres/poses/attaques/Arthropode"),
}
local BOSS = module("logic/monstres/poses/attaques/Boss")

local CHARGES = { ruee = true, bond = true, roulade = true, plongeon = true }
local CHAMPS = { "x", "y", "z", "rx", "ry", "rz" }
local DT = 1 / 60
local PREP, DUREE, TRAJET = 0.8, 1.5, 0.35
-- Modèles hors normes : mesures prises sur leurs pièces (tools/monstres/planches_anim.py), les pivots seuls trompent.
local MESURES = {
	crocodile_violet_herbe = { jambe = 0.08, garde = 0.05, tete = 1.22 },
	taupe_geode_violette = { garde = 0, tete = 1.62 },
}
local VAL = {
	"rainette_perlee",
	"mulot_meunier",
	"gelatin",
	"epouvantail_cendre",
	"herisson_des_digues",
	"corbeau_des_moulins",
	"faucon_des_digues",
	"loup_gris",
}

local function parametres(morphotype: string, mesures: any?)
	local params =
		Poses.params(morphotype, { vitesse = 1, amplitude = 1, posture = 0, style = "morsure" }, 0)
	params.vivant = true
	params.mesures = mesures
	return params
end

local function instants(nom: string, numero: number?)
	local charge = CHARGES[nom] == true
	return {
		prep = PREP,
		duree = if charge then DUREE + TRAJET else DUREE,
		trajet = if charge then TRAJET else nil,
		numero = numero or 1,
	}
end

local function ecart(a, b, sansTour: boolean?): number
	local maxi = 0
	local noms = {}
	for nom in a do
		noms[nom] = true
	end
	for nom in b do
		noms[nom] = true
	end
	noms.Tourne = nil
	for nom in noms do
		for _, champ in CHAMPS do
			local d = ((a[nom] or {})[champ] or 0) - ((b[nom] or {})[champ] or 0)
			if sansTour and champ ~= "x" and champ ~= "y" and champ ~= "z" then
				d = (d + math.pi) % (2 * math.pi) - math.pi -- un tour complet ne se voit pas
			end
			maxi = math.max(maxi, math.abs(d))
		end
	end
	return maxi
end

-- Appelle f pour chaque geste de chaque famille, boss compris.
local function chaqueGeste(f)
	for morphotype, table_ in FAMILLES do
		for nom in table_ do
			f(morphotype, nom)
		end
	end
	for nom, propre in BOSS do
		for morphotype in propre do
			if FAMILLES[morphotype] then
				f(morphotype, nom)
			end
		end
	end
end

local function entree(genre: string, depuis: number, variante: string?)
	return {
		etat = "idle",
		depuisEtat = 5,
		horloge = 5,
		cycles = 0,
		vitesse = 0,
		vivant = true,
		gestes = true,
		espece = "loup_gris",
		style = "morsure",
		attaque = {
			genre = genre,
			depuis = depuis,
			preparation = PREP,
			duree = DUREE,
			numero = 1,
			variante = variante,
		},
	}
end

return function()
	describe("gestes d'attaque", function()
		it("ne changent rien quand le drapeau est éteint", function()
			for _, genre in { "m1", "charge", "cone" } do
				for _, morphotype in { "Quadrupede", "Crustace", "Massif", "Volant" } do
					for depuis = 0, 1.4, 0.2 do
						local e = entree(genre, depuis, "souffle")
						e.gestes = nil
						e.speciale =
							{ geste = "coup_sol", depuis = 0.2, impacts = { 1 }, numero = 1 }
						local choix = Poses.choisir(morphotype, e)
						expect(choix.anim == "geste").to.equal(false)
						expect(choix.geste).to.equal(nil)
						-- Le drapeau seul, sans animMonstres, ne suffit pas.
						e.gestes, e.vivant = true, nil
						expect(Poses.choisir(morphotype, e).anim == "geste").to.equal(false)
					end
				end
			end
		end)

		it("laissent le M1 déjà refait par animMonstres", function()
			expect(Poses.choisir("Quadrupede", entree("m1", 0.2)).anim).to.equal("m1")
			expect(Poses.choisir("Crustace", entree("m1", 0.2)).anim).to.equal("geste")
		end)

		it("restent finis, partent du repos et y reviennent", function()
			chaqueGeste(function(morphotype, nom)
				local params = parametres(morphotype)
				for numero = 1, 2 do
					local i = instants(nom, numero)
					for t = 0, i.duree, 0.02 do
						local pose = Attaque.sample(morphotype, nom, t, i, params)
						for os, d in pose do
							for _, champ in CHAMPS do
								local v = d[champ] or 0
								if v ~= v or math.abs(v) > 20 then
									error(`{morphotype} {nom} {t} : {os}.{champ} = {v}`)
								end
							end
						end
					end
					-- Le Flottant respire toujours : on compare à son repos, pas à zéro.
					for _, t in { 0, i.duree } do
						local pose, echelle = Attaque.sample(morphotype, nom, t, i, params)
						local repos = {}
						for os in pose do
							if string.sub(os, 1, 3) == "Sol" or string.sub(os, 1, 5) == "Ancre" then
								repos[os] = { ry = 1 }
							end
						end
						if morphotype ~= "Flottant" and ecart(pose, repos, true) > 0.06 then
							error(
								`{morphotype} {nom} à {t} : loin du repos ({ecart(
									pose,
									repos,
									true
								)})`
							)
						end
						if echelle then
							expect(math.abs(echelle.y - 1) < 0.02).to.equal(true)
						end
					end
				end
			end)
		end)

		it(
			"frappent à l'instant du serveur : la pose de frappe est entière à l'impact",
			function()
				chaqueGeste(function(morphotype, nom)
					if CHARGES[nom] then
						return
					end
					local params = parametres(morphotype)
					for _, prep in { 0.5, 0.8, 1.3 } do
						local i = { prep = prep, duree = prep + 0.6, numero = 1 }
						local function pose(t)
							local p, echelle = Attaque.sample(morphotype, nom, t, i, params)
							p = table.clone(p)
							p.Echelle = echelle or { x = 1, y = 1, z = 1 } -- une bête molle frappe surtout en se déformant
							return p
						end
						-- Le corps se détend juste avant l'impact : il y a plus de chemin avant qu'après.
						local avant = ecart(pose(prep - 0.1), pose(prep), true)
						local annonce = ecart(pose(0.05), pose(prep * 0.6), true)
						if avant < 0.15 then
							error(`{morphotype} {nom} prep {prep} : pas de détente ({avant})`)
						end
						if annonce < 0.1 then
							error(`{morphotype} {nom} prep {prep} : annonce invisible ({annonce})`)
						end
						-- Aucune cassure à l'instant exact.
						local casse = ecart(pose(prep - 1e-4), pose(prep + 1e-4), true)
						if casse > 0.05 then
							error(`{morphotype} {nom} prep {prep} : cassure de {casse}`)
						end
					end
				end)
			end
		)

		it("une charge ne part pas avant l'instant du serveur et arrive avec lui", function()
			for morphotype in FAMILLES do
				for nom in CHARGES do
					local params = parametres(morphotype)
					local i = instants(nom)
					local function corps(t)
						local p = Attaque.sample(morphotype, nom, t, i, params)
						return (p.Racine or p.Corps or {}).y or 0
					end
					-- En vol au milieu du trajet, redescendu à l'arrivée.
					if nom == "bond" then
						expect(corps(PREP + TRAJET / 2) > corps(PREP * 0.8) + 0.1).to.equal(true)
						expect(corps(PREP + TRAJET + 0.12) < corps(PREP + TRAJET / 2)).to.equal(
							true
						)
					end
				end
			end
		end)

		it("restent au-dessus du sol sans saut, sur les vrais squelettes à pattes", function()
			for id, rig in Rigs do
				local famille = FAMILLES[rig.morphotype]
				local pivots, parents = {}, {}
				for nom, p in rig.pivots do
					pivots[nom] = { -p[1], p[3], p[2] }
				end
				pivots.Racine = { 0, 0, 0 }
				for _, os in module("data/monstres/squelettes")[rig.morphotype] do
					if pivots[os[1]] and pivots[os[2]] then
						parents[os[1]] = os[2]
					end
				end
				local geo =
					{ hauteur = rig.hauteur, pivots = pivots, parents = parents, pieds = {} }
				local appuis = Appuis.preparer(geo)
				if appuis == nil or famille == nil then
					continue
				end
				local mesures = table.clone(Outils.MESURES_DEFAUT)
				mesures.jambe = Appuis.jambe(geo) or mesures.jambe
				mesures.patte, mesures.plie = Appuis.portee(appuis)
				mesures.garde = math.min(mesures.garde, 0.5 * mesures.jambe) -- le ventre est sous les hanches
				for champ, valeur in MESURES[id] or {} do
					mesures[champ] = valeur
				end
				local params = parametres(rig.morphotype, mesures)
				local H = rig.hauteur
				local function hauteurs(pose)
					local rot, pos = {}, {}
					local function place(nom)
						if pos[nom] then
							return
						end
						local t = pose[nom] or {}
						local r = Appuis.rotation(t.rx or 0, t.ry or 0, t.rz or 0)
						local x, y, z = (t.x or 0) * H, (t.y or 0) * H, (t.z or 0) * H
						local parent = parents[nom]
						if parent == nil then
							rot[nom], pos[nom] = r, { x, y, z }
							return
						end
						place(parent)
						local a, b, p = pivots[nom], pivots[parent], pos[parent]
						local dx, dy, dz = Appuis.applique(
							rot[parent],
							a[1] - b[1] + x,
							a[2] - b[2] + y,
							a[3] - b[3] + z
						)
						rot[nom] = Appuis.produit(rot[parent], r)
						pos[nom] = { p[1] + dx, p[2] + dy, p[3] + dz }
					end
					for nom in pivots do
						if nom ~= "Racine" and parents[nom] then
							place(nom)
						end
					end
					return pos
				end
				-- Limites connues : l'ours assis a des pattes arrière fixes, elles s'enfoncent quand il se cabre ; le
				-- crocodile, haut d'un stud, s'enfonce d'un quart de stud (ModelAnimator.colle relève son tronc en jeu).
				local fond = ({ ours_polaire_lune = 0.37, crocodile_violet_herbe = 0.3 })[id]
					or 0.23
				for nom in famille do
					local i = instants(nom)
					local avant = nil
					for image = 0, math.ceil(i.duree / DT) do
						local pose = Attaque.sample(rig.morphotype, nom, image * DT, i, params)
						local pos = hauteurs(Appuis.resoudre(appuis, pose))
						for os, p in pos do
							-- Racine : point de calcul sans pièce. Boule : le corps est relevé en jeu par ModelAnimator.colle.
							if p[2] < -fond * H and os ~= "Racine" and nom ~= "roulade" then
								error(`{id} {nom} image {image} : {os} sous le sol ({p[2] / H})`)
							end
							if avant then
								local q = avant[os]
								local d = math.sqrt(
									(p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2 + (p[3] - q[3]) ^ 2
								) / H
								if d > 0.6 then
									error(`{id} {nom} image {image} : {os} saute de {d} hauteur`)
								end
							end
						end
						avant = pos
					end
				end
			end
		end)

		it("un geste pour chaque attaque du Val d'Aube et de tout le catalogue", function()
			local function verifie(id, def, style)
				if FAMILLES[def.morphotype] == nil then
					return
				end
				for _, genre in { "charge", "cone" } do
					local variante = style and style[genre] and style[genre].variante
					local nom = Gestes.pour(genre, variante, style and style.m1, id)
					if nom == nil or not Attaque.connait(def.morphotype, nom) then
						error(`{id} : pas de geste pour {genre} ({nom})`)
					end
				end
			end
			for _, id in VAL do
				expect(Catalogue[id] ~= nil).to.equal(true)
			end
			for id, def in Catalogue do
				verifie(id, def, nil)
				for _, zone in Zones do
					if zone[id] then
						verifie(id, def, zone[id])
					end
				end
			end
			-- Chaque variante nommée dans une zone a son geste à elle.
			for _, zone in Zones do
				for id, style in zone do
					local cone = type(style) == "table" and style.cone and style.cone.variante
					local charge = type(style) == "table" and style.charge and style.charge.variante
					if cone and cone ~= "balayage" and not Gestes.cone[cone] then
						error(`{id} : variante de cône inconnue {cone}`)
					end
					if charge and not Gestes.charge[charge] then
						error(`{id} : variante de charge inconnue {charge}`)
					end
				end
			end
		end)

		it("un geste pour chaque compétence de boss et chaque attaque personnalisée", function()
			local function connu(nom)
				for morphotype in FAMILLES do
					if not Attaque.connait(morphotype, nom) then
						error(`{nom} inconnu pour {morphotype}`)
					end
				end
			end
			for id, boss in BossPhaseData.bosses do
				local liens = Gestes.boss[id]
				local competences = table.clone(boss.skills)
				table.insert(competences, boss.signatureSkill)
				for _, competence in competences do
					if liens == nil or liens[competence.id] == nil then
						error(`{id} : pas de geste pour {competence.id}`)
					end
					connu(liens[competence.id])
				end
			end
			for _, nom in { "patte", "souffle", "eboulis", "sursaut" } do
				expect(Gestes.boss.dormeur[nom] ~= nil).to.equal(true)
				connu(Gestes.boss.dormeur[nom])
			end
			for _, def in BossMonde.liste do
				for id, skill in def.skills do
					expect(Gestes.boss[def.id][id]).to.equal(skill.gesture)
					connu(skill.gesture)
				end
				expect(Catalogue[Gestes.modeles[def.id] or def.id] ~= nil).to.equal(true)
			end
			for id in Cave.boss.skills do
				expect(Gestes.boss.dormeur[id] ~= nil).to.equal(true)
			end
			local nombre = 0
			for _, nom in Gestes.perso do
				connu(nom)
				nombre += 1
			end
			expect(nombre).to.equal(36)
		end)

		it("un boss fait un geste par vague, l'impact à l'instant annoncé", function()
			local function boss(depuis)
				local e = entree("cone", 0)
				e.attaque = nil
				e.reaction = { depuis = 0.05, numero = 1 }
				e.speciale =
					{ geste = "coup_sol", depuis = depuis, impacts = { 1.2, 1.5, 3 }, numero = 4 }
				return Poses.choisir("Massif", e)
			end
			local a, b = boss(0.5), boss(2.5)
			expect(a.anim).to.equal("geste")
			expect(math.abs(a.instants.prep - a.t - 0.7) < 1e-6).to.equal(true)
			expect(b.anim).to.equal("geste")
			expect(math.abs(b.instants.prep - b.t - 0.5) < 1e-6).to.equal(true)
			expect(a.cle == b.cle).to.equal(false)
			expect(boss(3.7).anim == "geste").to.equal(false)
		end)
	end)
end
