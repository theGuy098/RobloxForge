--!strict
-- Arbres, buissons et plantes du continent, posés autour des joueurs sur le terrain que TerrainContinent écrit, retirés
-- quand plus personne n'approche. Le choix (quoi, où, à quel niveau, dans quel budget) est pur : logic/SemisContinent.
-- Ce service tient l'horloge : une seule coroutine, qui rend la main dès que son temps d'image est écoulé.
-- Modèles : ServerStorage.BibliothequeVegetation.{proche,moyen,loin} (tools/studio/installer_vegetation_continent.luau).
-- Drapeau `vegetationContinent`, éteint par défaut ; sans bibliothèque, le service ne fait rien.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local ServerStorage = game:GetService("ServerStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local CarteRelief = require(Shared.logic.CarteRelief)
local Semis = require(Shared.logic.SemisContinent)
local Data = require(Shared.data.VegetationContinentData) :: any
local TerrainData = require(Shared.data.TerrainContinentData) :: any

local BIBLIOTHEQUE = "BibliothequeVegetation"
local DOSSIER = "VegetationContinent"
local NIVEAUX = { "proche", "moyen", "loin" }
local BUDGET = 0.0015 -- s par image (16,7 ms)
local PERIODE = 0.6 -- s entre deux passes
local HYSTERESE = 10 -- studs : un niveau ne change pas pour un pas de côté
local ENFONCE = 0.3 -- studs : le pied ne flotte pas sur une bosse
local SONDE = 60 -- studs au-dessus et au-dessous du sol de la carte où chercher le terrain écrit
local GENE = 7 -- studs : côté du cube où un arbre ne doit rien toucher de Workspace.Carte
local PIEDS = 5 -- studs : aucun tronc ne surgit sur un joueur
local LIMITE = 36000 -- au-delà, position de joueur incroyable (studs)

type Pose = { model: Model, niveau: number }
type Morceau = {
	plantes: { any },
	poses: { [number]: Pose },
	refus: { [number]: boolean }, -- un ouvrage posé occupe la place
	vu: number,
}

export type Mesures = {
	morceaux: number,
	plantes: number,
	triangles: number,
	pireImageMs: number,
}

local VegetationContinent = {}

local connection: RBXScriptConnection? = nil
local travail: thread? = nil
local dossier: Folder? = nil
local morceaux: { [string]: Morceau } = {}
local mesures: Mesures = { morceaux = 0, plantes = 0, triangles = 0, pireImageMs = 0 }
local echeance = 0
local repos = 0

local sol = RaycastParams.new()
sol.FilterType = Enum.RaycastFilterType.Include
sol.FilterDescendantsInstances = { Workspace.Terrain }
sol.IgnoreWater = false

local gene = OverlapParams.new()
gene.FilterType = Enum.RaycastFilterType.Include
gene.MaxParts = 1

local function pause()
	if os.clock() >= echeance then
		coroutine.yield()
	end
end

local function positions(): { Vector3 }
	local liste: { Vector3 } = {}
	for _, player in Players:GetPlayers() do
		local character = player.Character
		local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
		if root and root:IsA("BasePart") then
			local p = root.Position
			-- Le client commande la physique : NaN rend ces comparaisons fausses et la position est ignorée.
			if math.abs(p.X) < LIMITE and math.abs(p.Z) < LIMITE then
				table.insert(liste, p)
			end
		end
	end
	return liste
end

local function retirer(m: Morceau, index: number)
	local pose = m.poses[index]
	if pose then
		pose.model:Destroy()
		m.poses[index] = nil
	end
end

local function planter(
	bibliotheque: Instance,
	m: Morceau,
	index: number,
	niveau: number,
	joueurs: { Vector3 }
)
	local plante = m.plantes[index]
	local rang = bibliotheque:FindFirstChild(NIVEAUX[niveau])
	local modele = if rang then rang:FindFirstChild(plante.modele) else nil
	if not modele or not modele:IsA("Model") then
		return
	end
	local haut = Vector3.new(plante.x, plante.y + SONDE, plante.z)
	local touche = Workspace:Raycast(haut, Vector3.new(0, -2 * SONDE, 0), sol)
	if not touche or touche.Material == Enum.Material.Water then
		return
	end
	local pied = touche.Position
	if plante.famille == "arbre" then
		local carte = Workspace:FindFirstChild("Carte")
		if carte then
			gene.FilterDescendantsInstances = { carte }
			local centre = CFrame.new(pied + Vector3.new(0, GENE / 2 + 1, 0))
			if #Workspace:GetPartBoundsInBox(centre, Vector3.one * GENE, gene) > 0 then
				m.refus[index] = true
				return
			end
		end
		for _, p in joueurs do
			if (p - pied).Magnitude < PIEDS then
				return
			end
		end
	end
	local copie = modele:Clone()
	copie:ScaleTo(plante.echelle)
	copie:PivotTo(CFrame.new(pied - Vector3.new(0, ENFONCE, 0)) * CFrame.Angles(0, plante.angle, 0))
	retirer(m, index)
	copie.Parent = dossier
	m.poses[index] = { model = copie, niveau = niveau }
end

-- Niveau à garder : celui qui est posé tant qu'il reste juste à quelques pas près.
local function stable(plante: any, niveau: number, pose: Pose?, joueurs: { Vector3 }): number
	if not pose or pose.niveau == niveau then
		return niveau
	end
	local proche = math.huge
	for _, p in joueurs do
		proche = math.min(proche, math.sqrt((plante.x - p.X) ^ 2 + (plante.z - p.Z) ^ 2))
	end
	for _, ecart in { -HYSTERESE, HYSTERESE } do
		if Semis.niveau(Data, plante, proche + ecart) == pose.niveau then
			return pose.niveau
		end
	end
	return niveau
end

local function passe(bibliotheque: Instance, semis: Semis.Semis, anneaux: any, numero: number)
	local joueurs = positions()
	local voulu: { [string]: { [number]: number } } = {}
	local function plantes(i: number, k: number): { any }?
		local cle = `{i},{k}`
		local m = morceaux[cle]
		if not m then
			-- Sans sol au centre, le morceau n'est pas encore écrit (ou c'est la mer) : on reviendra.
			local centre =
				Vector3.new((i + 0.5) * Data.cote, TerrainData.sommet, (k + 0.5) * Data.cote)
			local creux = Vector3.new(0, TerrainData.fond - TerrainData.sommet, 0)
			if not Workspace:Raycast(centre, creux, sol) then
				return nil
			end
			m = { plantes = semis.morceau(i, k), poses = {}, refus = {}, vu = numero }
			morceaux[cle] = m
		end
		m.vu = numero
		return m.plantes
	end
	local triangles = 0
	for _, p in joueurs do
		local choisies, cout = Semis.choisir(Data, anneaux, p.X, p.Z, plantes, pause)
		triangles = math.max(triangles, cout)
		for _, choisie in choisies do
			local cle = `{choisie.i},{choisie.k}`
			local liste = voulu[cle] or {}
			voulu[cle] = liste
			liste[choisie.index] = math.min(liste[choisie.index] or 3, choisie.niveau)
		end
		pause()
	end
	-- Retraits d'abord : la place libérée sert aux poses.
	for cle, m in morceaux do
		if m.vu ~= numero then
			for index in m.poses do
				retirer(m, index)
				pause()
			end
			morceaux[cle] = nil
		else
			local liste = voulu[cle]
			for index in m.poses do
				if not liste or not liste[index] then
					retirer(m, index)
					pause()
				end
			end
		end
	end
	local total, poses = 0, 0
	for cle, liste in voulu do
		local m = morceaux[cle]
		if not m then
			continue
		end
		total += 1
		for index, niveau in liste do
			local pose = m.poses[index]
			local bon = stable(m.plantes[index], niveau, pose, joueurs)
			if not m.refus[index] and (not pose or pose.niveau ~= bon) then
				planter(bibliotheque, m, index, bon, joueurs)
				pause()
			end
			poses += if m.poses[index] then 1 else 0
		end
	end
	mesures.morceaux, mesures.plantes, mesures.triangles = total, poses, triangles
end

function VegetationContinent.start()
	if connection then
		return
	end
	local bibliotheque = ServerStorage:FindFirstChild(BIBLIOTHEQUE)
	if not bibliotheque then
		warn(`[VegetationContinent] ServerStorage.{BIBLIOTHEQUE} absente : rien n'est semé.`)
		return
	end
	local folder = Instance.new("Folder")
	folder.Name = DOSSIER
	folder.Parent = Workspace
	dossier = folder

	local carte = require(Shared.data.carte) :: any
	local rects = table.clone(TerrainData.sculptees)
	for _, rect in carte.calmes do
		table.insert(rects, rect) -- villes et bâtiments géants
	end
	local couloirs: string = TerrainData.couloirs
	local ecrit = Workspace.Terrain:GetAttribute("TerrainEcrit")
	if type(ecrit) == "string" then
		couloirs = `{couloirs};{ecrit}`
	end
	local semis = Semis.new(Data, CarteRelief.new(carte), { rects = rects, couloirs = couloirs })
	local anneaux = Semis.anneaux(Data.cote, Data.rayon)

	local numero = 0
	connection = RunService.Heartbeat:Connect(function(dt: number)
		repos -= dt
		local co = travail
		if not co or coroutine.status(co) == "dead" then
			if repos > 0 then
				return
			end
			repos = PERIODE
			numero += 1
			local n = numero
			co = coroutine.create(function()
				passe(bibliotheque, semis, anneaux, n)
			end)
			travail = co
		end
		local debut = os.clock()
		echeance = debut + BUDGET
		local ok, err = coroutine.resume(co :: thread)
		if not ok then
			warn("[VegetationContinent] " .. tostring(err))
		end
		mesures.pireImageMs = math.max(mesures.pireImageMs, (os.clock() - debut) * 1000)
	end)
end

function VegetationContinent.stop()
	if connection then
		connection:Disconnect()
		connection = nil
	end
	if travail and coroutine.status(travail) == "suspended" then
		coroutine.close(travail)
	end
	travail = nil
	if dossier then
		dossier:Destroy()
		dossier = nil
	end
	table.clear(morceaux)
end

function VegetationContinent.mesurer(): Mesures
	return table.clone(mesures)
end

return VegetationContinent
