--!strict
-- Affiche les arbres premium selon la distance. Le serveur ne pose que la version lointaine (étiquette ArbrePremium) ;
-- près de la caméra, ce contrôleur la cache et place une copie locale moyenne ou proche, reprise d'une réserve.
-- Même principe que VilleLodController : échange par distance, rien de détruit côté serveur, compatible streaming.
-- Attributs posés par tools/studio/installer_arbres.luau : Modele, Biome, Graine, et Voisin et Melange aux frontières.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ArbresLod = require(Shared.logic.ArbresLod)
local ColorationArbres = require(Shared.logic.ColorationArbres)
local QualityController = require(script.Parent.QualitySafe)
local VentController = require(script.Parent.VentController)

local TAG = "ArbrePremium"
local BIBLIOTHEQUE = "ModelesArbres" -- ReplicatedStorage : dossiers proche et moyen, un Model par arbre
local PERIODE = 0.25 -- secondes entre deux passages
local ECHANGES = 3 -- arbres échangés au plus par passage, pour étaler le coût
local RESERVE = 24 -- copies gardées de côté pour resservir

type Fiche = { x: number, z: number, niveau: ArbresLod.Niveau, base: Model, copie: Model? }

local ArbresLodController = {}

local fiches: { Fiche } = {}
local connections: { RBXScriptConnection } = {}
local reserve: { Model } = {}
local dossier: Folder? = nil

local function cacher(base: Model, cache: boolean)
	for _, piece in base:GetDescendants() do
		if piece:IsA("MeshPart") then
			piece.LocalTransparencyModifier = if cache then 1 else 0
		end
	end
end

local function rendre(copie: Model)
	VentController.retirer(copie)
	copie.Parent = nil
	if #reserve < RESERVE then
		table.insert(reserve, copie)
	else
		copie:Destroy()
	end
end

local function prendre(niveau: string, modele: string): Model?
	local cle = niveau .. "/" .. modele
	for i, copie in reserve do
		if copie:GetAttribute("Cle") == cle then
			table.remove(reserve, i)
			return copie
		end
	end
	local bibliotheque = ReplicatedStorage:FindFirstChild(BIBLIOTHEQUE)
	local rang = bibliotheque and bibliotheque:FindFirstChild(niveau)
	local source = rang and rang:FindFirstChild(modele)
	if source == nil or not source:IsA("Model") then
		return nil
	end
	local copie = source:Clone()
	copie:SetAttribute("Cle", cle)
	return copie
end

-- Rend faux si le modèle manque dans la bibliothèque : l'arbre garde alors sa version lointaine.
local function montrer(fiche: Fiche, niveau: ArbresLod.Niveau): boolean
	local base = fiche.base
	local neuve: Model? = nil
	if niveau ~= "loin" then
		neuve = prendre(niveau, tostring(base:GetAttribute("Modele")))
		if neuve == nil then
			return false
		end
		neuve:ScaleTo(base:GetScale())
		neuve:PivotTo(base:GetPivot())
		local palette = ColorationArbres.pour(
			tostring(base:GetAttribute("Biome")),
			(base:GetAttribute("Graine") :: number?) or 0,
			base:GetAttribute("Voisin") :: string?,
			base:GetAttribute("Melange") :: number?
		)
		if palette ~= nil then
			ColorationArbres.appliquer(neuve, palette)
		end
		neuve.Parent = dossier
		VentController.inscrire(neuve, tostring(base:GetAttribute("Modele")))
	end
	cacher(base, neuve ~= nil)
	if fiche.copie ~= nil then
		rendre(fiche.copie)
	end
	fiche.copie, fiche.niveau = neuve, niveau
	return true
end

local function ajouter(instance: Instance)
	if instance:IsA("Model") then
		local p = instance:GetPivot().Position
		table.insert(fiches, { x = p.X, z = p.Z, niveau = "loin", base = instance })
	end
end

local function retirer(instance: Instance)
	for i, fiche in fiches do
		if fiche.base == instance then
			if fiche.copie ~= nil then
				rendre(fiche.copie)
			end
			table.remove(fiches, i)
			return
		end
	end
end

local function echelle(): number
	local controller = QualityController :: any
	if type(controller.preset) == "function" then
		return controller.preset().viewDistanceScale or 1
	end
	return 1
end

local function passage()
	local camera = Workspace.CurrentCamera
	if camera == nil or #fiches == 0 then
		return
	end
	local oeil = camera.CFrame.Position
	for i, c in ArbresLod.changements(fiches :: any, oeil.X, oeil.Z, echelle()) do
		if i > ECHANGES then
			return
		end
		montrer(fiches[c.indice], c.niveau)
	end
end

function ArbresLodController.start()
	if #connections > 0 then
		return
	end
	local d = Instance.new("Folder")
	d.Name = "ArbresProches"
	d.Parent = Workspace
	dossier = d
	for _, instance in CollectionService:GetTagged(TAG) do
		ajouter(instance)
	end
	table.insert(connections, CollectionService:GetInstanceAddedSignal(TAG):Connect(ajouter))
	table.insert(connections, CollectionService:GetInstanceRemovedSignal(TAG):Connect(retirer))
	local ecoule = 0
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			ecoule += dt
			if ecoule >= PERIODE then
				ecoule = 0
				passage()
			end
		end)
	)
end

-- Arrête l'échange et remet partout la version lointaine.
function ArbresLodController.stop()
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, fiche in fiches do
		if fiche.copie ~= nil then
			VentController.retirer(fiche.copie)
			fiche.copie:Destroy()
			cacher(fiche.base, false)
		end
	end
	table.clear(fiches)
	for _, copie in reserve do
		copie:Destroy()
	end
	table.clear(reserve)
	if dossier ~= nil then
		dossier:Destroy()
		dossier = nil
	end
end

return ArbresLodController
