--!strict
-- Drapeau `petitsObjets3d` : le sac de dos modelé (ReplicatedStorage.ObjetsTenus.sac_dos, posé par
-- art/export/petits_objets/installer_petits_objets.luau) est porté à chaque apparition. Origine du modèle : centre de
-- UpperTorso, R15 seulement. Drapeau éteint ou modèle absent : rien. Pendant les gestes qui montrent leur propre sac,
-- ui/HeldObjects l'efface chez le client.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local ServerConfig = require(ReplicatedStorage:WaitForChild("Shared").data.ServerConfig)

local SacDosService = {}

local NOM = "SacDos"
local LARGEUR_TORSE = 2 -- studs : largeur pour laquelle le sac est modelé
local PETITE_PIECE = 0.8 -- studs : pas d'ombre en dessous
local demarre = false

local function modele(): Model?
	local dossier = ReplicatedStorage:FindFirstChild("ObjetsTenus")
	local source = if dossier then dossier:FindFirstChild("sac_dos") else nil
	return if source ~= nil and source:IsA("Model") then source else nil
end

local function porter(character: Model)
	local source = modele()
	if source == nil then
		return
	end
	local torse = character:WaitForChild("UpperTorso", 10)
	if
		torse == nil
		or not torse:IsA("BasePart")
		or character:FindFirstChild(NOM) ~= nil
		or source.PrimaryPart == nil
	then
		return
	end
	local sac = source:Clone()
	local racine = sac.PrimaryPart :: BasePart
	sac.Name = NOM
	sac:ScaleTo(torse.Size.X / LARGEUR_TORSE)
	sac:PivotTo(torse.CFrame)
	for _, part in sac:GetDescendants() do
		if part:IsA("BasePart") then
			part.Anchored, part.Massless = false, true
			part.CanCollide, part.CanQuery, part.CanTouch = false, false, false
			if part.Size.Magnitude < PETITE_PIECE then
				part.CastShadow = false
			end
		end
	end
	local soudure = Instance.new("WeldConstraint")
	soudure.Part0, soudure.Part1, soudure.Parent = torse, racine, racine
	sac.Parent = character
end

local function suivre(player: Player)
	player.CharacterAdded:Connect(porter)
	local character = player.Character
	if character then
		task.spawn(porter, character)
	end
end

function SacDosService.start()
	if demarre or (ServerConfig.features :: any).petitsObjets3d ~= true then
		return
	end
	demarre = true
	Players.PlayerAdded:Connect(suivre)
	for _, player in Players:GetPlayers() do
		suivre(player)
	end
end

return SacDosService
