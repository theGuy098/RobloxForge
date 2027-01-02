--!strict
-- Applique logic/Deplacement aux articulations (drapeau `animDeplacement`) : lu par AnimPlayer à chaque image, pour
-- chaque personnage. Rend des poses avec leur poids (elles remplacent la locomotion de Roblox) et des rotations qui
-- s'ajoutent au buste. Ne joue rien et n'envoie rien.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimDef = require(Shared.logic.combat.AnimDef)
local Deplacement = require(Shared.logic.Deplacement)
local Rig = require(Shared.data.combat.Rig)

local DeplacementCorps = {}

export type Corps = {
	humanoid: Humanoid,
	root: BasePart,
	joints: { [string]: any },
	category: string?,
	arme: boolean, -- arme en main : la garde tient le haut du corps
	action: boolean,
	loin: boolean,
}
export type Rendu = {
	pose: { [string]: CFrame },
	part: { [string]: number },
	ajout: { [string]: CFrame },
}
type Memoire = {
	suivi: Deplacement.Suivi,
	mode: string?,
	sample: AnimDef.Sample,
	depart: { [string]: CFrame },
	transition: number,
	pente: number,
	course: number,
	mal: number,
	sonde: number,
	profondeur: number?,
	echelle: boolean,
	rendu: Rendu,
}

local FONDU = 0.24 -- d'une pose de déplacement à l'autre (s)
local ENTREE, SORTIE, COUP = 1 / 0.14, 1 / 0.2, 1 / 0.07 -- vitesse des poids (par seconde)
local A_L_EAU = 1 / 0.35 -- se coucher dans l'eau prend plus de temps que lever les bras en sautant
local SONDE = 0.25 -- délai entre deux sondages de l'eau ou de la paroi (s)
local COURT = 17 -- studs/s : au-dessus, on court
local BRAS_GAUCHE = { LeftShoulder = true, LeftElbow = true, LeftWrist = true }
local HAUT: { [string]: boolean } = Rig.upperBody

local memoires: { [Humanoid]: Memoire } = setmetatable({}, { __mode = "k" }) :: any

local function memoire(humanoid: Humanoid): Memoire
	local m = memoires[humanoid]
	if m == nil then
		m = {
			suivi = Deplacement.suivi(),
			mode = nil,
			sample = {},
			depart = {},
			transition = 1,
			pente = 0,
			course = 0,
			mal = 0,
			sonde = 0,
			profondeur = nil,
			echelle = false,
			rendu = { pose = {}, part = {}, ajout = {} },
		}
		memoires[humanoid] = m
	end
	return m
end

local function vers(valeur: number, but: number, pas: number): number
	return if valeur < but then math.min(but, valeur + pas) else math.max(but, valeur - pas)
end

local function euler(x: number, y: number, z: number): CFrame
	return CFrame.fromEulerAnglesYXZ(math.rad(x), math.rad(y), math.rad(z))
end

local function sonder(m: Memoire, corps: Corps, etat: string)
	local root = corps.root
	local params = RaycastParams.new()
	if etat == "Swimming" then
		params.FilterType = Enum.RaycastFilterType.Include
		params.FilterDescendantsInstances = { Workspace.Terrain }
		params.IgnoreWater = false
		local hit =
			Workspace:Raycast(root.Position + Vector3.new(0, 8, 0), Vector3.new(0, -12, 0), params)
		m.profondeur = if hit ~= nil and hit.Material == Enum.Material.Water
			then hit.Position.Y - root.Position.Y + 1
			else nil
	else
		params.FilterType = Enum.RaycastFilterType.Exclude
		params.FilterDescendantsInstances = { root.Parent :: Instance }
		local hit = Workspace:Raycast(root.Position, root.CFrame.LookVector * 3, params)
		m.echelle = hit ~= nil and hit.Instance:IsA("TrussPart")
	end
end

-- Le moteur penche déjà un peu le nageur, selon les cas : on repart de la verticale du monde, sans supposer combien.
local function couche(root: BasePart, pente: number): CFrame
	local look = root.CFrame.LookVector
	if math.sqrt(look.X * look.X + look.Z * look.Z) < 0.2 then
		look = root.CFrame.UpVector * (if look.Y > 0 then -1 else 1)
	end
	local lacet = CFrame.fromEulerAnglesYXZ(0, math.atan2(-look.X, -look.Z), 0)
	return root.CFrame.Rotation:Inverse() * lacet * euler(-pente, 0, 0)
end

function DeplacementCorps.avancer(
	corps: Corps,
	etatHumain: Enum.HumanoidStateType,
	dt: number
): Rendu?
	local humanoid, root = corps.humanoid, corps.root
	-- En selle, le corps appartient à MontureAffichage ; on repartira de zéro à terre.
	local player = Players:GetPlayerFromCharacter(root.Parent :: any)
	if player ~= nil and player:GetAttribute("MountId") ~= nil then
		memoires[humanoid] = nil
		return nil
	end
	local m = memoire(humanoid)
	local etat = etatHumain.Name
	local v = root.AssemblyLinearVelocity
	local vitesse = math.sqrt(v.X * v.X + v.Z * v.Z)
	local nage, grimpe = etat == "Swimming", etat == "Climbing"
	if nage or grimpe then
		m.sonde -= dt
		if m.sonde <= 0 then
			m.sonde = SONDE
			sonder(m, corps, etat)
		end
	else
		m.sonde = 0
	end
	local contexte: Deplacement.Contexte = {
		etat = etat,
		vitesse = vitesse,
		vy = v.Y,
		profondeur = m.profondeur,
		echelle = m.echelle,
		categorie = corps.category,
		action = corps.action,
		vie = humanoid.Health / math.max(1, humanoid.MaxHealth),
	}
	local choix = Deplacement.avancer(m.suivi, contexte, dt)
	m.pente += (Deplacement.inclinaison(contexte) - m.pente) * math.min(1, dt * 6)

	local rendu = m.rendu
	local mode = if choix ~= nil then choix.id else nil
	if mode ~= m.mode then
		m.mode = mode
		m.depart = table.clone(rendu.pose)
		m.transition = 0
	end
	m.transition = math.min(1, m.transition + dt / FONDU)
	local k = m.transition * m.transition * (3 - 2 * m.transition)
	local sample: AnimDef.Sample? = nil
	if choix ~= nil then
		sample = AnimDef.sample(Deplacement.def(choix.id), choix.t, m.sample)
	end
	local utile = false
	for nom in corps.joints do
		local valeurs = if sample ~= nil then sample[nom] else nil
		if valeurs ~= nil then
			local haut = HAUT[nom]
			if mode == "blesse" then
				if corps.arme or not BRAS_GAUCHE[nom] then
					valeurs = nil
				end
			elseif nage then
				-- Un coup garde ses bras ; les jambes nagent toujours.
				if corps.action and haut then
					valeurs = nil
				end
			elseif not grimpe and haut and corps.arme then
				valeurs = nil
			end
		end
		local poids = rendu.part[nom] or 0
		if valeurs ~= nil then
			local cible = euler(valeurs[1], valeurs[2], valeurs[3])
			if nom == "Root" then
				local hauteur = (humanoid.HipHeight + root.Size.Y / 2) / -Rig.floorY
				local echelle = math.clamp(hauteur, 0.5, 2)
				if nage then
					cible = couche(root, m.pente) * cible
				end
				if valeurs[4] then
					cible = CFrame.new(
						valeurs[4] * echelle,
						valeurs[5] * echelle,
						valeurs[6] * echelle
					) * cible
				end
			end
			local depart = if poids > 0 and k < 1 then m.depart[nom] else nil
			rendu.pose[nom] = if depart ~= nil then depart:Lerp(cible, k) else cible
			poids = vers(poids, 1, dt * (if nage then A_L_EAU else ENTREE))
		else
			poids = vers(poids, 0, dt * (if corps.action then COUP else SORTIE))
		end
		rendu.part[nom] = poids
		if poids <= 0 then
			rendu.pose[nom] = nil
		else
			utile = true
		end
	end

	-- Ce qui s'ajoute au buste : jamais pendant un coup, jamais de loin.
	local auSol = Deplacement.SOL[etat] == true and not corps.loin
	local libre = auSol and not corps.action
	local course = if libre then math.clamp((vitesse - COURT) / 5, 0, 1) else 0
	local retrait = if corps.action then COUP else 1 / 0.25
	m.course = vers(m.course, course, dt * retrait)
	m.mal = vers(m.mal, if libre and m.suivi.blesse then 1 else 0, dt * retrait)
	table.clear(rendu.ajout)
	if (m.course > 0 or m.mal > 0) and not corps.loin then
		local hanche = corps.joints.RightHip
		local jambe = 0
		if hanche ~= nil then
			local x = (hanche.Transform :: CFrame):ToEulerAnglesYXZ()
			jambe = math.deg(x)
		end
		local taille, cou = Deplacement.ajout(corps.category, jambe, m.course, m.mal)
		rendu.ajout.Waist = euler(taille[1], taille[2], taille[3])
		rendu.ajout.Neck = euler(cou[1], cou[2], cou[3])
		utile = true
	end
	return if utile then rendu else nil
end

return DeplacementCorps
