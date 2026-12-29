--!strict
-- Pose un meuble à côté de chaque repère de service de Workspace.ReperesServices (drapeau `mobilierServices`).
-- Le repère invisible et son étiquette ne bougent pas, sauf celui du marché, qui suit son comptoir à côté du coffre.
-- Le meuble n'est jamais étiqueté. Modèle : ReplicatedStorage.CarteVisuals.mobilier_services.<nom>, installé par
-- tools/studio/installer_carte_neufs.luau ; absent : rien n'est posé, et le journal le dit une fois.
-- NON VÉRIFIÉ EN STUDIO.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Data = require(Shared.data.MobilierServicesData)
local ServicesVilleData = require(Shared.data.ServicesVilleData)
local CarteNoms = require(Shared.data.carte.CarteNoms)
local MobilierServices = require(Shared.logic.MobilierServices)
local SafeTeleport = require(script.Parent.SafeTeleport)

local DOSSIER = "MobilierServices"
local POSE = "Meuble"
-- Les repères arrivent en rafale : on attend qu'ils soient tous là, pour que les rayons du sol ne touchent aucun
-- meuble (secondes).
local ATTENTE = 1

local MobilierServicesService = {}

local started = false
local prevus = false
local signales: { [string]: boolean } = {}

local function gabarit(nom: string): Model?
	local racine = ReplicatedStorage:FindFirstChild(Data.dossier)
	local domaine = racine and racine:FindFirstChild(Data.domaine)
	local modele = domaine and domaine:FindFirstChild(nom)
	-- L'attribut garantit que le pivot est au sol, au milieu du meuble, façade vers +z.
	if modele and modele:IsA("Model") and modele:GetAttribute("OrigineAuSol") == true then
		return modele
	end
	if not signales[nom] then
		signales[nom] = true
		warn(
			`[MobilierServices] modèle absent ou mal installé : {Data.dossier}.{Data.domaine}.{nom}`
		)
	end
	return nil
end

local function invisible(nom: string, cf: CFrame, taille: Vector3, parent: Instance): Part
	local piece = Instance.new("Part")
	piece.Name = nom
	piece.Size = taille
	piece.CFrame = cf
	piece.Anchored = true
	piece.CanTouch = false
	piece.CastShadow = false
	piece.Transparency = 1
	piece.Parent = parent
	return piece
end

local function meubler(source: Model, pose: MobilierServices.Pose, parent: Instance)
	local fiche = Data.modeles[pose.modele]
	local repere = CFrame.new(pose.x, pose.y, pose.z) * CFrame.Angles(0, pose.lacet, 0)

	local meuble = Instance.new("Model")
	meuble.Name = pose.modele

	local visuel = source:Clone()
	local teinte = fiche.teintes[pose.teinte]
	for _, piece in visuel:GetDescendants() do
		if piece:IsA("BasePart") then
			piece.Anchored = true
			piece.CanCollide = false
			piece.CanQuery = false
			piece.CanTouch = false
			local couleur = teinte and teinte[piece.Name]
			if couleur then
				piece.Color = Color3.fromRGB(couleur[1], couleur[2], couleur[3])
			end
		end
	end
	visuel:PivotTo(repere)
	visuel.Parent = meuble

	for _, b in fiche.boites do
		local cf = repere * CFrame.new(b[1], b[2], b[3]) * CFrame.Angles(0, math.rad(b[7]), 0)
		invisible("Solide", cf, Vector3.new(b[4], b[5], b[6]), meuble)
	end

	for _, l in (fiche.lumieres or {}) :: { { number } } do
		local support =
			invisible("Lumiere", repere * CFrame.new(l[1], l[2], l[3]), Vector3.one, meuble)
		support.CanCollide = false
		support.CanQuery = false
		local lumiere = Instance.new("PointLight")
		lumiere.Range = l[4]
		lumiere.Brightness = l[5]
		lumiere.Color = Color3.fromRGB(l[6], l[7], l[8])
		lumiere.Shadows = false
		lumiere.Parent = support
	end

	meuble.Parent = parent
end

local function poser()
	local reperesDossier = Workspace:FindFirstChild("ReperesServices")
	if reperesDossier == nil then
		return
	end
	local pieces: { BasePart } = {}
	local reperes: { MobilierServices.Repere } = {}
	for _, piece in reperesDossier:GetChildren() do
		if piece:IsA("BasePart") then
			for _, service in Data.services do
				if CollectionService:HasTag(piece, service.tag) then
					local at = piece.Position
					table.insert(pieces, piece)
					table.insert(
						reperes,
						{ tag = service.tag, nom = piece.Name, x = at.X, y = at.Y, z = at.Z }
					)
					break
				end
			end
		end
	end

	local coffres: { [string]: { number } } = {}
	for id, ville in ServicesVilleData.villes do
		coffres[id] = ville.coffre
	end
	local plan = MobilierServices.plan(Data, reperes, CarteNoms.villes :: any, coffres)

	-- Le sol du comptoir est cherché avant de poser quoi que ce soit.
	for _, pose in plan do
		if pose.sorte == "marche" then
			local pieds = SafeTeleport.find(pose.x, pose.z)
			if pieds and math.abs(pieds.Y - pose.y) <= ServicesVilleData.toleranceSol then
				pose.y = pieds.Y
			end
		end
	end

	local parent = Workspace:FindFirstChild(DOSSIER)
	if parent == nil then
		local dossier = Instance.new("Folder")
		dossier.Name = DOSSIER
		dossier.Parent = Workspace
		parent = dossier
	end

	for _, pose in plan do
		local piece = pieces[pose.repere]
		if piece:GetAttribute(POSE) then
			continue
		end
		local source = gabarit(pose.modele)
		if source then
			piece:SetAttribute(POSE, true)
			if pose.sorte == "marche" then
				piece.Position = Vector3.new(pose.x, pose.y + 1, pose.z)
			end
			meubler(source, pose, parent :: Instance)
		end
	end
end

local function prevoir()
	if prevus then
		return
	end
	prevus = true
	task.delay(ATTENTE, function()
		prevus = false
		poser()
	end)
end

function MobilierServicesService.start()
	if started or (ServerConfig.features :: any).mobilierServices ~= true then
		return
	end
	started = true
	local function suivre(dossier: Instance)
		dossier.ChildAdded:Connect(prevoir)
		prevoir()
	end
	local present = Workspace:FindFirstChild("ReperesServices")
	if present then
		suivre(present)
		return
	end
	local attente: RBXScriptConnection
	attente = Workspace.ChildAdded:Connect(function(enfant)
		if enfant.Name == "ReperesServices" then
			attente:Disconnect()
			suivre(enfant)
		end
	end)
end

return MobilierServicesService
