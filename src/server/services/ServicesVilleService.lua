--!strict
-- Pose au démarrage un repère invisible étiqueté à chaque point dont le drapeau est allumé (coffres, passeurs,
-- crime, prison, guilde), une seule fois. À démarrer AVANT CrimeService et PrisonService, qui lisent les étiquettes
-- dès leur démarrage.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local ServicesVilleData = require(Shared.data.ServicesVilleData)
local Textes = require(Shared.data.textes.ServicesVille)
local SafeGround = require(Shared.logic.SafeGround)
local ServicesVille = require(Shared.logic.ServicesVille)
local SafeTeleport = require(script.Parent.SafeTeleport)

-- Mêmes rayons que les passeurs : le continent monte à 2 800 studs.
local CAST_TOP = 3200
local CAST_LENGTH = 3600

local ServicesVilleService = {}

local started = false

-- Sol sûr (hors de l'eau et d'un mur) près du point ; à défaut, le point des données (terrain pas encore écrit).
local function sol(x: number, y: number, z: number): Vector3
	SafeGround.CONFIG.castTop = CAST_TOP
	SafeGround.CONFIG.castLength = CAST_LENGTH
	local pieds = SafeTeleport.find(x, z)
	if pieds ~= nil and math.abs(pieds.Y - y) <= ServicesVilleData.toleranceSol then
		return pieds
	end
	return Vector3.new(x, y, z)
end

-- Une pièce invisible, sans collision, portant l'étiquette.
function ServicesVilleService.poser(
	tag: string,
	nom: string,
	x: number,
	y: number,
	z: number
): BasePart
	local dossier = Workspace:FindFirstChild("ReperesServices")
	if dossier == nil then
		dossier = Instance.new("Folder")
		dossier.Name = "ReperesServices"
		dossier.Parent = Workspace
	end
	local piece = Instance.new("Part")
	piece.Name = nom
	piece.Size = Vector3.new(2, 2, 2)
	piece.Position = sol(x, y, z) + Vector3.new(0, 1, 0)
	piece.Anchored = true
	piece.CanCollide = false
	piece.CanQuery = false
	piece.CanTouch = false
	piece.CastShadow = false
	piece.Transparency = 1
	CollectionService:AddTag(piece, tag)
	piece.Parent = dossier
	return piece
end

local function existants(tag: string): { ServicesVille.Existant }
	local liste = {}
	for _, piece in CollectionService:GetTagged(tag) do
		if piece:IsA("BasePart") then
			table.insert(liste, { nom = piece.Name, x = piece.Position.X, z = piece.Position.Z })
		end
	end
	return liste
end

local function inviteGuilde(piece: BasePart)
	local invite = Instance.new("ProximityPrompt")
	invite.Name = "GuildeOuvrir"
	invite.ActionText = Textes.fr.repere_guilde_action
	invite.ObjectText = Textes.fr.repere_guilde_objet
	invite.MaxActivationDistance = 10
	invite.RequiresLineOfSight = false
	invite.Parent = piece
end

-- Appelé une fois par drapeau allumé (voir branchement) : le premier appel pose tout.
function ServicesVilleService.start()
	if started then
		return
	end
	started = true
	for _, repere in ServicesVille.reperes(ServicesVilleData, ServerConfig.features :: any) do
		if not ServicesVille.dejaPose(ServicesVilleData, repere, existants(repere.tag)) then
			local piece =
				ServicesVilleService.poser(repere.tag, repere.nom, repere.x, repere.y, repere.z)
			if repere.sorte == "guichet" then
				inviteGuilde(piece)
			end
		end
	end
end

return ServicesVilleService
