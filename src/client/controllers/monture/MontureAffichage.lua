--!strict
-- Montre la monture de chaque joueur monté (attribut « MountId », posé par le serveur) : le modèle
-- sous lui, ses allures, et la pose du cavalier. Chaque client le fait pour tous les joueurs ; rien de
-- physique n'est déplacé, le personnage garde sa collision au niveau du sol.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Allures = require(Shared.logic.montures.Allures)
local MontureModele = require(script.Parent.MontureModele)

-- Montée et descente (s).
local TRANSITION = 0.35
-- Au-delà de cette distance à la caméra, la monture n'est plus animée.
local DISTANCE_ANIMEE = 250
-- Vide sous les pieds (studs) à partir duquel le cavalier est en l'air.
local SEUIL_AIR = 1.2

type Cavalier = {
	personnage: Model,
	id: string,
	monture: MontureModele.Monture,
	etat: Allures.Etat,
	k: number, -- 0 à pied, 1 en selle
	sort: boolean, -- en train de descendre
	moteurs: { [string]: Motor6D },
	camera: number, -- hauteur ajoutée à la caméra du joueur local
}

local MontureAffichage = {}

local cavaliers: { [Player]: Cavalier } = {}
local dossier: Folder? = nil
local started = false

local function moteursDe(personnage: Model): { [string]: Motor6D }
	local moteurs = {}
	for _, item in personnage:GetDescendants() do
		if item:IsA("Motor6D") then
			moteurs[item.Name] = item
		end
	end
	return moteurs
end

local function transformDe(t: Allures.Transform?, unite: number): CFrame
	local p: Allures.Transform = t or {}
	return CFrame.new((p.x or 0) * unite, (p.y or 0) * unite, (p.z or 0) * unite)
		* CFrame.fromOrientation(p.rx or 0, p.ry or 0, p.rz or 0)
end

local function vecteur(p: Allures.Point): Vector3
	return Vector3.new(p[1], p[2], p[3])
end

local function orientation(b: Allures.Base): CFrame
	return CFrame.fromMatrix(Vector3.zero, vecteur(b.droite), vecteur(b.haut), vecteur(b.arriere))
end

-- Pose un maillon à l'orientation voulue et renvoie le repère de la pièce qu'il porte.
local function orienter(parent: CFrame, m: Motor6D, voulue: CFrame, k: number): CFrame
	local t = (parent * m.C0).Rotation:Inverse() * voulue * m.C1.Rotation
	m.Transform = m.Transform:Lerp(t, k)
	return parent * m.C0 * t * m.C1:Inverse()
end

-- Bras ou jambe vers une cible (monde). `haut`, `bas`, `bout` : les trois Motor6D ; `tronc` : la pièce
-- qui porte le premier. Renvoie le point atteint, ou nil si l'avatar n'a pas ces articulations.
local function tendre(
	moteurs: { [string]: Motor6D },
	noms: { string },
	tronc: CFrame,
	base: CFrame,
	cible: Vector3,
	pole: Vector3,
	sens: number,
	k: number
): Vector3?
	local haut: Motor6D? = moteurs[noms[1]]
	local bas: Motor6D? = moteurs[noms[2]]
	local bout: Motor6D? = moteurs[noms[3]]
	if haut == nil or bas == nil or bout == nil then
		return nil
	end
	local premier = bas.C0.Position - haut.C1.Position
	local second = bout.C0.Position - bas.C1.Position
	-- L'épaule R15 pivote à côté de l'os : on part de l'os.
	local depart = (tronc * haut.C0 * CFrame.new(premier.X, 0, 0)).Position
	local a = Vector3.new(0, premier.Y, premier.Z).Magnitude
	local b = Vector3.new(0, second.Y, second.Z).Magnitude
	local function local_(v: Vector3): Allures.Point
		return { v.X, v.Y, v.Z }
	end
	local un, deux, atteint = Allures.membre(
		local_(base:PointToObjectSpace(depart)),
		local_(base:PointToObjectSpace(cible)),
		a,
		b,
		local_(pole),
		sens
	)
	local milieu = orienter(tronc, haut, base.Rotation * orientation(un), k)
	local fin = orienter(milieu, bas, base.Rotation * orientation(deux), k)
	-- La botte reste à plat, la main dans le prolongement de l'avant-bras.
	local dernier = if sens < 0 then base.Rotation else base.Rotation * orientation(deux)
	orienter(fin, bout, dernier, k)
	return base:PointToWorldSpace(vecteur(atteint))
end

local function retirer(player: Player)
	local c = cavaliers[player]
	if c == nil then
		return
	end
	cavaliers[player] = nil
	c.monture.modele:Destroy()
	for _, moteur in c.moteurs do
		if moteur.Parent ~= nil then
			moteur.Transform = CFrame.identity
		end
	end
	local humanoid = c.personnage:FindFirstChildOfClass("Humanoid")
	if humanoid ~= nil then
		humanoid.CameraOffset -= Vector3.new(0, c.camera, 0)
	end
end

local function opacite(monture: MontureModele.Monture, k: number)
	for _, part in monture.parties do
		part.LocalTransparencyModifier = 1 - k
	end
end

local function animer(player: Player, dt: number)
	local personnage = player.Character
	local humanoid = personnage and personnage:FindFirstChildOfClass("Humanoid")
	local root = personnage and personnage:FindFirstChild("HumanoidRootPart")
	local voulu = player:GetAttribute("MountId")
	local c: Cavalier? = cavaliers[player]
	if
		personnage == nil
		or humanoid == nil
		or humanoid.Health <= 0
		or root == nil
		or not root:IsA("BasePart")
	then
		retirer(player)
		return
	end
	if c ~= nil and (c.personnage ~= personnage or (type(voulu) == "string" and c.id ~= voulu)) then
		retirer(player)
		c = nil
	end
	if c == nil then
		if type(voulu) ~= "string" or dossier == nil then
			return
		end
		local nouveau: Cavalier = {
			personnage = personnage,
			id = voulu,
			monture = MontureModele.creer(voulu, dossier),
			etat = Allures.nouveau(),
			k = 0,
			sort = false,
			moteurs = moteursDe(personnage),
			camera = 0,
		}
		cavaliers[player] = nouveau
		c = nouveau
	end
	assert(c ~= nil, "cavalier absent")

	c.sort = type(voulu) ~= "string"
	c.k = math.clamp(c.k + (if c.sort then -dt else dt) / TRANSITION, 0, 1)
	if c.sort and c.k <= 0 then
		retirer(player)
		return
	end
	local k = c.k * c.k * (3 - 2 * c.k)

	local camera = workspace.CurrentCamera
	local loin = camera ~= nil
		and player ~= Players.LocalPlayer
		and (camera.CFrame.Position - root.Position).Magnitude > DISTANCE_ANIMEE
	opacite(c.monture, if loin then 0 else k)
	if loin then
		return
	end

	-- Sol sous les pieds, et vide éventuel (saut, chute).
	local debout = humanoid.HipHeight + root.Size.Y / 2
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = { personnage :: Instance, (dossier :: any) :: Instance }
	params.RespectCanCollide = true
	local hit = workspace:Raycast(root.Position, Vector3.new(0, -debout - 12, 0), params)
	local vide = if hit then root.Position.Y - hit.Position.Y - debout else 12
	local v = root.AssemblyLinearVelocity
	local enLAir = vide > SEUIL_AIR
	local vitesse = Vector3.new(v.X, 0, v.Z).Magnitude
	local poseMonture, poseCavalier = Allures.avancer(c.etat, c.id, dt, vitesse, v.Y, enLAir)

	-- La monture est posée sous le personnage, la selle à son aplomb ; elle monte du sol en apparaissant.
	local look = root.CFrame.LookVector
	local cap = math.atan2(-look.X, -look.Z)
	local pieds = root.Position.Y - debout
	local base = CFrame.new(root.Position.X, pieds, root.Position.Z)
		* CFrame.Angles(0, cap, 0)
		* CFrame.new(0, -(1 - k) * 1.5, -c.monture.assise.Z)
	local racinePose = transformDe(poseMonture.Racine, c.monture.hauteur)
	c.monture.racine.CFrame = base * racinePose
	for nom, m in c.monture.moteurs do
		m.Transform = transformDe(poseMonture[nom], c.monture.hauteur)
	end
	-- Selle et tête calculées le long de la chaîne : les pièces ne bougent qu'après la physique.
	local function piece(nom: string): CFrame
		local chaine: { Motor6D } = {}
		local maillon = nom
		while c.monture.moteurs[maillon] do
			local m = c.monture.moteurs[maillon]
			table.insert(chaine, 1, m)
			maillon = (m.Part0 :: BasePart).Name
		end
		local cf = c.monture.racine.CFrame
		for _, m in chaine do
			cf = cf * m.C0 * m.Transform * m.C1:Inverse()
		end
		return cf
	end
	local selle = piece("Colonne") * c.monture.selleRepos

	local tronc: Motor6D? = c.moteurs.Root
	local bassin = tronc and tronc.Part1
	local hauteurSelle = c.monture.assise.Y
	local montee = 0
	if tronc ~= nil and bassin ~= nil and tronc.Part0 ~= nil then
		local t: Allures.Transform = poseCavalier.Root or {}
		local repos = root.CFrame * tronc.C0 * tronc.C1:Inverse()
		local dessous = repos.Position.Y - bassin.Size.Y / 2 - pieds
		-- Bassin voulu : posé sur la selle animée, puis décollé et penché selon l'allure.
		local assis = selle
			* CFrame.new(0, bassin.Size.Y / 2 + (t.y or 0), 0)
			* CFrame.fromOrientation(t.rx or 0, 0, 0)
		local voulue = (tronc.Part0.CFrame * tronc.C0):Inverse() * assis * tronc.C1
		tronc.Transform = tronc.Transform:Lerp(voulue, k)
		local lieu = tronc.Part0.CFrame * tronc.C0 * tronc.Transform * tronc.C1:Inverse()
		montee = (hauteurSelle - dessous) * k

		local buste = lieu
		for _, nom in { "Waist", "Neck" } do
			local m: Motor6D? = c.moteurs[nom]
			if m ~= nil then
				m.Transform = m.Transform:Lerp(transformDe(poseCavalier[nom], 1), k)
				if nom == "Waist" then
					buste = lieu * m.C0 * m.Transform * m.C1:Inverse()
				end
			end
		end

		-- Pieds dans les étriers, mains sur les rênes : points pris dans le repère de la selle.
		local pied, main = Allures.harnais(c.id)
		local assise = c.monture.assise
		local avance = (poseCavalier.Mains and poseCavalier.Mains.z) or 0
		for i, cote in { "Left", "Right" } do
			local s = if i == 1 then -1 else 1
			local jambe = c.moteurs[cote .. "Ankle"]
			local botte = jambe and jambe.Part1
			local semelle = if jambe and botte then jambe.C1.Position.Y + botte.Size.Y / 2 else 0.3
			local etrier = selle * (Vector3.new(pied[1] * s, pied[2] + semelle, pied[3]) - assise)
			tendre(
				c.moteurs,
				{ cote .. "Hip", cote .. "Knee", cote .. "Ankle" },
				lieu,
				selle,
				etrier,
				Vector3.new(0.6 * s, 0, -1),
				-1,
				k
			)
			local prise = selle * (Vector3.new(main[1] * s, main[2], main[3] + avance) - assise)
			local atteint = tendre(
				c.moteurs,
				{ cote .. "Shoulder", cote .. "Elbow", cote .. "Wrist" },
				buste,
				selle,
				prise,
				Vector3.new(s, -0.6, 0.3),
				1,
				k
			)
			local rene = c.monture.renes[i]
			if rene ~= nil and atteint ~= nil then
				local mors = (piece("Tete") * c.monture.mors[i]).Position
				rene.Size = Vector3.new(0.09, 0.09, (atteint - mors).Magnitude)
				rene.CFrame = CFrame.lookAt((atteint + mors) / 2, atteint)
			end
		end
	end

	if player == Players.LocalPlayer then
		humanoid.CameraOffset += Vector3.new(0, montee - c.camera, 0)
		c.camera = montee
	end
end

function MontureAffichage.start()
	assert(not started, "MontureAffichage already started")
	started = true
	local f = Instance.new("Folder")
	f.Name = "Montures"
	f.Parent = workspace
	dossier = f
	Players.PlayerRemoving:Connect(retirer)
	-- Après les animations du moteur : les Transform posés ici l'emportent.
	RunService.PreSimulation:Connect(function(dt: number)
		for _, player in Players:GetPlayers() do
			if cavaliers[player] ~= nil or player:GetAttribute("MountId") ~= nil then
				animer(player, dt)
			end
		end
	end)
end

return MontureAffichage
