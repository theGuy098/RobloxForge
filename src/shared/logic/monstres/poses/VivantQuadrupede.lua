--!strict
-- Quadrupèdes « vivants » (drapeau animMonstres) : pieds posés sans glisser, poids du corps, coup net, mort lourde.
-- Le mouvement du dos, du cou et de la queue vient toujours de Quadrupede (allures comprises) ; ce module remplace les
-- pattes par des appuis (poses/Appuis les plie avec les longueurs du modèle) et ajoute le poids.
-- Repère : avant -Z ; rx positif lève le museau. Positions en fraction de la hauteur.

local Outils = require("./Outils")
local Quadrupede = require("./Quadrupede")
local Types = require("../../../data/monstres/types")

type Pose = Types.Pose
type Echelle = Types.Echelle
type Allure = {
	appui: number, -- part du cycle où le pied porte
	demi: number, -- demi-pas, en longueur de patte
	leve: number, -- levée du pied, en longueur de patte
	roule: number, -- le talon se lève avant le départ (rad)
	depart: { [string]: number }, -- instant du cycle où chaque pied se pose
}

local VivantQuadrupede = {}

local TAU = math.pi * 2
local PI = math.pi

local PATTES = { "AvG", "AvD", "ArG", "ArD" }
local OS_PATTES = {
	"EpauleAvG",
	"EpauleAvD",
	"CoudeAvG",
	"CoudeAvD",
	"PatteAvG",
	"PatteAvD",
	"HancheArG",
	"HancheArD",
	"GenouArG",
	"GenouArD",
	"PatteArG",
	"PatteArD",
}

local MARCHE: Allure = {
	appui = 0.64,
	demi = 0.42,
	leve = 0.24,
	roule = 0.55,
	depart = { ArG = 0, AvG = 0.25, ArD = 0.5, AvD = 0.75 },
}
local TROT: Allure = {
	appui = 0.38,
	demi = 0.5,
	leve = 0.36,
	roule = 0.7,
	depart = { ArG = 0, AvD = 0, ArD = 0.5, AvG = 0.5 },
}
local GALOP: Allure = {
	appui = 0.27,
	demi = 0.58,
	leve = 0.42,
	roule = 0.85,
	depart = { ArG = 0, ArD = 0.1, AvG = 0.46, AvD = 0.57 },
}
-- Bond d'une grenouille ou d'un lapin : les quatre pieds portent ensemble, puis le corps vole (milieu du vol à 0,25,
-- comme l'allure « bondissant » de Quadrupede).
local BOND: Allure = {
	appui = 0.32,
	demi = 0.5,
	leve = 0.38,
	roule = 0.9,
	depart = { AvG = 0.56, AvD = 0.56, ArG = 0.62, ArD = 0.62 },
}
local BOND_FIN = 0.94 -- instant du cycle où les derniers pieds quittent le sol
local BOND_VOL = 0.62 -- part du cycle en vol
local BOND_HAUT = 0.12 -- part de la hauteur, en plus du vol de l'allure
-- Course : une foulée ne descend pas sous cette longueur (studs). Une petite bête à pleine vitesse ferait sinon plus de
-- six cycles par seconde, illisibles à 30 images par seconde ; le pied glisse un peu, personne ne le voit.
local FOULEE_COURSE_MIN = 2.2
local FOULEE_BOND_MIN = 4 -- course en bonds
-- De combien le corps peut descendre pour allonger le pas (part de la hauteur des hanches).
local BAS_MARCHE, BAS_COURSE = 0.86, 0.72
-- Largeur de tête (part de la hauteur) au-delà de laquelle le cou plie moins.
local TETE_ORDINAIRE = 0.5
-- Queue plus courte que cela (part de la hauteur) : la piqûre se fait du corps entier, épines en avant.
local QUEUE_MIN = 0.9
-- Sommets du saut dans le cycle du galop et du trot (milieu des temps de suspension).
local GALOP_ENVOL = 0.43
local TROT_ENVOL = 0.44
-- Un pas ne dépasse pas cette part de la hauteur : une bête haute sur pattes ne fait pas le grand écart.
local PAS_MAX = 0.3

-- M1 : suite du geste après la fin de l'attaque du serveur, tant que le monstre ne bouge pas.
local STYLES_PATTES: { [string]: boolean } = {
	griffes = true,
	ecrasement = true,
	coup_poing = true,
	lame = true,
	pince = true,
	tentacule = true,
}
local STYLES_QUEUE: { [string]: boolean } = { coup_queue = true, piqure = true }
local STYLES_DEUX_PATTES: { [string]: boolean } = { ecrasement = true, pince = true }

-- Mort : au-delà de cette largeur (part de la hauteur) le corps s'écrase sur le ventre au lieu de basculer.
local ENVERGURE_VENTRE = 1.02
local GARDE_DOS = 0.2 -- vide sous le ventre en dessous duquel ce corps large finit sur le dos
local MORT_DOS = 3.05 -- rad : à plat sur le dos (de biais, les boîtes tournées des pièces tiendraient le corps en l'air)

local ajoute, entre, lisse, sol = Outils.ajoute, Outils.entre, Outils.lisse, Outils.sol

-- Pose de Quadrupede sans ses pattes.
local function corpsDe(anim: string, t: number, params: any): (Pose, Echelle?)
	local pose, echelle = Quadrupede.sample(anim :: any, t, params)
	for _, os in OS_PATTES do
		pose[os] = nil
	end
	return pose, echelle
end

local function planter(pose: Pose, ecart: number?)
	for _, nom in PATTES do
		local cote = if string.sub(nom, 3) == "G" then -1 else 1
		sol(pose, nom, cote * (ecart or 0), 0, 0, 0, 1)
	end
end

local function demiPas(allure: Allure, params: any): number
	local bas = if allure == MARCHE then BAS_MARCHE else BAS_COURSE
	return math.min(
		PAS_MAX,
		allure.demi * Outils.mesures(params).jambe,
		Outils.demiMax(params, bas)
	)
end

local function bondit(params: any): boolean
	return params.allure == "bondissant" and Outils.mesures(params).plie == true
end

local function allureMarche(params: any): Allure
	return if bondit(params) then BOND else MARCHE
end

local function allureCourse(params: any): Allure
	if bondit(params) then
		return BOND
	end
	return if Quadrupede.galope(params) then GALOP else TROT
end

local function pattes(pose: Pose, cycle: number, allure: Allure, params: any)
	local jambe = Outils.mesures(params).jambe
	local demi = demiPas(allure, params)
	local leve = allure.leve * jambe * math.clamp(Quadrupede.leveeAllure(params.allure), 0.45, 1.3)
	for _, nom in PATTES do
		local avant = string.sub(nom, 1, 2) == "Av"
		local boite = params.allure == "boiteux" and nom == "AvG"
		local z, y, rx = Outils.pas(
			(cycle - allure.depart[nom]) % 1,
			allure.appui,
			demi,
			leve * (if boite then 0.4 else 1),
			allure.roule * (if avant then 1.15 else 1),
			0.12
		)
		-- Vus de face, les pieds passent un peu sous le corps : le poids est porté.
		local cote = if string.sub(nom, 3) == "G" then 1 else -1
		sol(pose, nom, cote * 0.12 * jambe * 0.5, y, z, rx, 1)
	end
end

-- Bond : poussée des postérieurs (museau levé), vol, réception sur les antérieurs.
local function bond(anim: string, t: number, params: any): Pose
	local pose = corpsDe(anim, t, params)
	local cycle = (t + params.phase) % 1
	local a = math.clamp(params.amplitude, 0.7, 1.2)
	local u = (cycle - BOND_FIN) % 1
	local vol = Outils.borne(u / BOND_VOL)
	-- Au sol : le corps s'écrase à la réception, se tasse, puis repart.
	local appui = math.sin(PI * Outils.borne((u - BOND_VOL) / (1 - BOND_VOL)))
	ajoute(pose, "Racine", {
		y = BOND_HAUT * a * 4 * vol * (1 - vol) - 0.02 * appui,
		rx = 0.14 * a * math.sin(TAU * vol),
	})
	ajoute(pose, "Tete", { rx = -0.08 * a * math.sin(TAU * vol) })
	pattes(pose, cycle, BOND, params)
	return pose
end

local function marche(t: number, params: any): Pose
	if bondit(params) then
		return bond("marche", t, params)
	end
	local pose = corpsDe("marche", t, params)
	local cycle = (t + params.phase) % 1
	local a = math.clamp(params.amplitude, 0.5, 1.5)
	local w = TAU * cycle
	-- Le poids passe d'un côté à l'autre : le corps va au-dessus des pattes qui portent (gauche à cycle 0,3).
	local cote = math.cos(w - TAU * 0.3)
	local epaules = math.cos(2 * (w - TAU * 0.05)) -- +1 : épaules hautes, au milieu d'un appui avant
	local hanches = math.cos(2 * (w - TAU * 0.3))
	ajoute(pose, "Racine", { x = -0.022 * a * cote, rz = 0.035 * a * cote })
	ajoute(
		pose,
		"Bassin",
		{ y = 0.012 * a * hanches, rz = -0.05 * a * cote, ry = 0.05 * a * math.sin(w) }
	)
	ajoute(pose, "Poitrine", { y = 0.014 * a * epaules, rz = 0.05 * a * math.cos(w - TAU * 0.55) })
	ajoute(pose, "Cou", { rx = -0.09 * a * epaules - 0.05, rz = -0.04 * a * cote })
	ajoute(pose, "Tete", { rx = 0.05 * a * epaules + 0.04 })
	pattes(pose, cycle, MARCHE, params)
	return pose
end

local function course(t: number, params: any): Pose
	if bondit(params) then
		return bond("course", t, params)
	end
	local pose = corpsDe("course", t, params)
	local cycle = (t + params.phase) % 1
	local a = math.clamp(params.amplitude, 0.5, 1.4)
	local w = TAU * cycle
	local allure = allureCourse(params)
	if allure == GALOP then
		local envol = math.cos(2 * (w - TAU * GALOP_ENVOL))
		-- Poussée des postérieurs : l'avant monte ; réception sur les antérieurs : l'avant plonge.
		local cabre = math.sin(w + 0.25)
		ajoute(pose, "Racine", { y = 0.045 * a * (envol + 0.4), rx = 0.09 * a * cabre })
		ajoute(pose, "Colonne", { rx = -0.1 * a * math.sin(w - 0.5) })
		ajoute(pose, "Bassin", { rx = -0.08 * a * cabre })
		ajoute(pose, "Cou", { rx = -0.1 * a * cabre })
		ajoute(pose, "Tete", { rx = 0.03 * a * cabre })
		ajoute(pose, "Queue1", { rx = -0.12 * a * envol })
	else
		local envol = math.cos(2 * (w - TAU * TROT_ENVOL))
		ajoute(pose, "Racine", { y = 0.032 * a * (envol + 0.4), rz = 0.03 * a * math.sin(w) })
		ajoute(pose, "Cou", { rx = -0.07 * a * envol })
		ajoute(pose, "Queue1", { rx = -0.1 * a * envol })
	end
	pattes(pose, cycle, allure, params)
	return pose
end

---------------------------------------------------------------------------------------------------
-- Attaque

-- Coup porté de la tête : le corps se tasse sur l'arrière, puis tout part vers l'avant, antérieurs jetés devant.
-- `grosse` : part gardée des angles du cou. Une tête énorme (grenouille) taperait le sol et soulèverait le corps.
local function coupTete(
	pose: Pose,
	c: Outils.Coup,
	a0: number,
	L: number,
	style: string?,
	grosse: number
)
	local arme, frappe = c.arme, c.frappe
	local a = a0
	local fente = (0.5 + 0.45 * (1 - grosse)) * L * a -- cou raide : c'est le corps qui bondit
	local basse = style == "corne" or style == "coup_tete"
	local cote = if c.numero % 2 == 1 then 1 else -1
	ajoute(pose, "Racine", {
		z = 0.24 * L * arme - fente * frappe,
		y = -0.2 * L * arme - 0.1 * L * frappe,
		rx = 0.12 * arme - 0.13 * grosse * frappe,
	})
	a = a0 * grosse
	ajoute(pose, "Colonne", { rx = a * (0.08 * arme - 0.1 * frappe) })
	ajoute(pose, "Bassin", { rx = -0.05 * arme })
	if basse then
		-- Corne : tête au ras du sol, puis relevée d'un coup.
		ajoute(pose, "Cou", { rx = a * (-0.75 * arme + 0.35 * frappe) })
		ajoute(pose, "Tete", { rx = a * (-0.35 * arme + 0.4 * frappe) })
	else
		ajoute(pose, "Cou", { rx = a * (0.5 * arme - 0.2 * frappe), ry = 0.14 * cote * arme })
		ajoute(pose, "Tete", {
			rx = a * (0.02 * arme - 0.02 * frappe),
			rz = 0.28 * a * cote * frappe,
		})
	end
	-- Gueule grande ouverte pendant l'élan ; elle se referme pile à l'impact (crachat : elle reste ouverte).
	local gueule = if style == "crachat" then 0.9 * frappe + 0.15 * arme else 0.85 * arme
	ajoute(pose, "Machoire", { rx = -math.min(0.95, gueule * a0) })
	ajoute(pose, "Queue1", { rx = -0.35 * arme + 0.3 * frappe })
	ajoute(pose, "Queue2", { rx = -0.3 * arme + 0.3 * frappe })
	for _, nom in PATTES do
		local avant = string.sub(nom, 1, 2) == "Av"
		local s = if string.sub(nom, 3) == "G" then -1 else 1
		if avant then
			-- Les antérieurs se posent devant : en l'air pendant la détente, au sol à l'impact.
			local devant = if s == cote then 0.95 else 0.7
			sol(
				pose,
				nom,
				s * 0.06 * L * (arme + frappe),
				0.3 * L * math.sin(PI * frappe),
				-fente * devant * frappe,
				0,
				1
			)
		else
			sol(pose, nom, s * 0.08 * L * arme, 0, 0, -0.55 * frappe, 1)
		end
	end
end

-- Coup porté des pattes : le corps se dresse sur l'arrière, la patte monte, puis s'abat devant.
local function coupPattes(pose: Pose, c: Outils.Coup, a: number, L: number, style: string)
	local arme, frappe = c.arme, c.frappe
	local deux = STYLES_DEUX_PATTES[style] == true
	local bras = if c.numero % 2 == 1 then "AvD" else "AvG"
	local cote = if bras == "AvD" then 1 else -1
	local dresse = (if deux then 0.42 else 0.26) * a
	ajoute(pose, "Racine", {
		z = 0.2 * L * arme - 0.38 * L * frappe,
		y = -0.06 * L * arme - 0.2 * L * frappe,
		rx = dresse * arme - 0.12 * frappe,
		ry = if deux then 0 else a * cote * (-0.16 * arme + 0.2 * frappe),
	})
	ajoute(pose, "Colonne", { rx = a * (0.12 * arme - 0.1 * frappe) })
	ajoute(pose, "Poitrine", {
		ry = if deux then 0 else a * cote * (-0.16 * arme + 0.18 * frappe),
		rz = if deux then 0 else 0.12 * cote * arme,
	})
	ajoute(pose, "Cou", { rx = a * (-0.05 * arme - 0.2 * frappe) })
	ajoute(pose, "Tete", { rx = -0.1 * frappe - dresse * 0.5 * arme })
	ajoute(pose, "Machoire", { rx = -0.45 * arme - 0.3 * frappe })
	ajoute(pose, "Queue1", { rx = 0.3 * arme - 0.3 * frappe, ry = -0.3 * cote * (arme - frappe) })
	for _, nom in PATTES do
		local avant = string.sub(nom, 1, 2) == "Av"
		local s = if string.sub(nom, 3) == "G" then -1 else 1
		if not avant then
			sol(pose, nom, s * 0.1 * L * arme, 0, 0, -0.35 * frappe, 1)
		elseif deux or nom == bras then
			-- Haut et en dehors, puis devant et en travers : la patte trace un arc.
			local arc = math.sin(PI * frappe)
			sol(
				pose,
				nom,
				s * L * (0.3 * arme - (if deux then 0.05 else 0.4) * frappe),
				L * (1.05 * a * arme + 0.35 * arc),
				-L * (0.25 * arme + 0.95 * a * frappe + 0.3 * arc),
				0.7 * arme - 0.2 * arc,
				1
			)
		else
			sol(pose, nom, s * 0.05 * L * arme, 0, -0.22 * L * frappe, 0, 1)
		end
	end
end

local function m1(t: number, params: any): (Pose, Echelle?)
	local duree = params.duree or 0.7
	local prep = params.prep or duree * 0.6
	local fin = duree + (params.traine or 0)
	local c = Outils.coup(t, prep, fin, params.coups or 1, params.intervalle or 0.25)
	local a = math.clamp(params.amplitude, 0.75, 1.3)
	local L = math.clamp(Outils.mesures(params).jambe, 0.22, 0.46)
	local style = params.style
	local queue = Outils.mesures(params).queue
	if style and STYLES_QUEUE[style] and queue and queue < QUEUE_MIN then
		style = "corne"
	end
	local pose: Pose = {}
	local echelle: Echelle? = nil
	if style and STYLES_QUEUE[style] then
		-- Le geste de queue d'origine, aux nouveaux instants : coup à la moitié de sa durée.
		local u = if t < prep
			then 0.32 * c.arme + (if c.frappe > 0 then 0.32 * (1 - c.arme) + 0.18 * c.frappe else 0)
			else 0.5 + 0.5 * (1 - c.frappe)
		local p2 = table.clone(params)
		p2.duree = 1
		pose, echelle = corpsDe("m1", u, p2)
		local cote = if style == "coup_queue" then 1 else 0
		ajoute(pose, "Racine", {
			ry = a * cote * (-0.35 * c.arme + 0.55 * c.frappe),
			y = -0.12 * L * (c.arme + c.frappe),
			z = if cote == 0 then L * (0.12 * c.arme - 0.35 * c.frappe) else 0,
		})
		planter(pose, 0.1 * L * c.arme)
	elseif style and STYLES_PATTES[style] then
		coupPattes(pose, c, a, L, style)
	else
		if style == nil and params.membre == "Tete" then
			style = "coup_tete"
		end
		local tete = math.max(0.1, Outils.mesures(params).tete)
		coupTete(pose, c, a, L, style, math.clamp(TETE_ORDINAIRE / tete, 0.3, 1))
		if style == "crachat" then
			local g = 0.07 * c.arme
			echelle = { x = 1 + g, y = 1 + g, z = 1 + g }
		end
	end
	ajoute(pose, "Cou", { rx = params.posture * 1.5 })
	ajoute(pose, "Tete", { rx = -params.posture * 0.9 })
	return pose, echelle
end

---------------------------------------------------------------------------------------------------
-- Mort (1,4 s) : genoux qui cèdent, chute qui accélère, choc, petit rebond, puis la tête et la queue retombent.

local CEDE_FIN = 0.42
local CHOC = 0.86
local REBOND_FIN = 1.14

local function mort(t: number, params: any): Pose
	local m = Outils.mesures(params)
	local L = m.jambe
	local cote = if params.phase < 0.5 then 1 else -1
	local cede = entre(t, 0, CEDE_FIN)
	local q = Outils.borne((t - CEDE_FIN * 0.75) / (CHOC - CEDE_FIN * 0.75))
	local chute = q * q * (1.6 - 0.6 * q) -- accélère comme une chute
	local rebond = if t > CHOC
		then math.sin(PI * Outils.borne((t - CHOC) / (REBOND_FIN - CHOC)))
		else 0
	local relache = entre(t, CHOC - 0.05, CHOC + 0.3) -- la tête touche le sol après le corps
	local pose: Pose = {}
	pose.Vie = { x = Outils.borne((t - 0.15) / 0.8), y = chute }

	-- Large, bas et sans ailes (grenouille, hérisson) : sur le dos. Sur le ventre, il aurait l'air au repos.
	local dos = m.envergure > ENVERGURE_VENTRE and m.aile ~= true and m.garde < GARDE_DOS
	local tour = if dos then MORT_DOS else PI / 2
	if m.envergure > ENVERGURE_VENTRE and not dos then
		-- Corps large ou ailé : les pattes s'écartent et le ventre s'écrase au sol.
		local bas = math.max(m.garde, 0.25 * L)
		ajoute(pose, "Racine", {
			y = -0.35 * bas * cede - 0.65 * bas * chute + 0.05 * bas * rebond,
			rx = -0.1 * cede * (1 - chute),
			rz = cote * (0.05 * cede + 0.23 * chute),
		})
		ajoute(pose, "Colonne", { rx = -0.06 * cede + 0.03 * chute })
		ajoute(
			pose,
			"Cou",
			{ rx = 0.15 * cede * (1 - relache) - 0.12 * relache, ry = 0.25 * cote * relache }
		)
		ajoute(pose, "Tete", { rx = 0.05 * relache, rz = 0.2 * cote * relache })
		ajoute(pose, "AileG", { rz = 0.4 * chute + 0.12 * rebond })
		ajoute(pose, "AileD", { rz = -0.4 * chute - 0.12 * rebond })
		for _, nom in PATTES do
			local avant = string.sub(nom, 1, 2) == "Av"
			local s = if string.sub(nom, 3) == "G" then -1 else 1
			local k = 0.25 * cede + 0.75 * chute
			sol(pose, nom, s * 0.55 * L * k, 0, (if avant then -0.9 else 0.85) * L * k, 0, 1)
		end
	else
		pose.Vie.y = math.min(1, 2 * chute) -- les pattes cèdent : le tronc porte dès la mi-chute, le corps ne flotte pas
		ajoute(pose, "Racine", {
			x = 0.3 * cote * chute,
			y = -0.42 * L * cede * (1 - chute) + 0.1 * chute + 0.02 * rebond,
			rx = 0.03 * cede * (1 - chute),
			rz = cote * (0.1 * cede * (1 - chute) + tour * chute - 0.13 * rebond),
		})
		ajoute(pose, "Colonne", { rx = -0.1 * cede, ry = -0.05 * cote * chute })
		-- La tête pend pendant la chute, traîne derrière le corps, puis se pose dans l'alignement du dos.
		ajoute(pose, "Cou", {
			rx = -0.16 * cede,
			rz = cote * (-0.4 * chute * (1 - relache) + 0.06 * relache),
		})
		ajoute(
			pose,
			"Tete",
			{ rx = -0.08 * cede * (1 - relache), rz = cote * (-0.25 * chute * (1 - relache)) }
		)
		for _, nom in PATTES do
			local avant = string.sub(nom, 1, 2) == "Av"
			local s = if string.sub(nom, 3) == "G" then -1 else 1
			-- Pieds plantés tant que le corps est debout, puis pattes molles, repliées vers le ventre.
			sol(
				pose,
				nom,
				s * 0.08 * L * cede,
				0,
				(if avant then -0.05 else 0.05) * cede,
				0,
				1 - lisse(chute * (if dos then 5 else 1.6))
			)
			local dessus = if s == cote then 1 else 0 -- la patte du dessus retombe vers le sol
			-- Les pattes sont déjà pliées quand le corps bascule : il tombe, il ne se redresse pas.
			local mou = math.max(cede, chute) * (1 - 0.15 * rebond)
			if avant then
				ajoute(pose, "Epaule" .. nom, {
					rx = (if dessus == 1 then 0.6 else 0.95) * mou,
					rz = -s * 0.16 * dessus * relache,
				})
				ajoute(pose, "Coude" .. nom, { rx = (if dessus == 1 then -1 else -1.75) * mou })
				ajoute(pose, "Patte" .. nom, { rx = -0.3 * mou })
			else
				ajoute(pose, "Hanche" .. nom, {
					rx = (if dessus == 1 then 0.4 else 0.85) * mou,
					rz = -s * 0.16 * dessus * relache,
				})
				ajoute(pose, "Genou" .. nom, { rx = (if dessus == 1 then -0.6 else -1.15) * mou })
				ajoute(pose, "Patte" .. nom, { rx = -0.3 * mou })
			end
		end
	end
	ajoute(pose, "Machoire", { rx = -0.35 * relache })
	ajoute(
		pose,
		"Queue1",
		{ rx = 0.35 * cede * (1 - relache) + 0.1 * relache, ry = -0.2 * cote * relache }
	)
	ajoute(pose, "Queue2", { rx = 0.25 * cede * (1 - relache), ry = -0.15 * cote * relache })
	return pose
end

---------------------------------------------------------------------------------------------------

-- Pose, ou nil si cette animation reste celle de Quadrupede.
function VivantQuadrupede.sample(anim: string, t: number, params: any): (Pose?, Echelle?)
	if anim == "marche" then
		return marche(t, params), nil
	elseif anim == "course" then
		return course(t, params), nil
	elseif anim == "m1" then
		return m1(t, params)
	elseif anim == "mort" then
		return mort(t, params), nil
	elseif anim == "repos" or anim == "reaction" or anim == "etourdi" then
		-- Le corps bouge, les pieds restent plantés.
		local pose, echelle = corpsDe(anim, t, params)
		if anim == "reaction" then
			local k = math.sin(PI * Outils.borne(t / (params.duree or 0.45)) ^ 0.6)
			ajoute(pose, "Racine", { z = 0.05 * k, y = -0.03 * k, rx = 0.06 * k })
		end
		planter(pose, if anim == "etourdi" then 0.05 else 0)
		return pose, echelle
	end
	return nil, nil
end

-- Studs parcourus par cycle : ce que le pied recule à l'appui, rapporté à la part du cycle où il porte.
function VivantQuadrupede.foulee(anim: string, hauteur: number, params: any): number
	local allure = if anim == "marche" then allureMarche(params) else allureCourse(params)
	local foulee = 2 * demiPas(allure, params) / allure.appui * hauteur
	if anim == "marche" then
		return foulee
	end
	return math.max(foulee, if allure == BOND then FOULEE_BOND_MIN else FOULEE_COURSE_MIN)
end

return VivantQuadrupede
