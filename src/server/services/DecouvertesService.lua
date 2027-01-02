--!strict
-- Découvertes de route côté serveur : pose un petit repère à chaque lieu, voit qui s'en approche, note et paie une
-- seule fois. Règles dans shared/logic/Decouvertes. Drapeau `decouvertes`, éteint : `start` ne fait rien.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local Data = require(Shared.data.DecouvertesData)
local CarteRelief = require(Shared.logic.CarteRelief)
local Decouvertes = require(Shared.logic.Decouvertes)
local DataService = require(script.Parent.Parent.persistence.DataService)
local ProgressionService = require(script.Parent.ProgressionService)
local RemoteService = require(script.Parent.Parent.remotes.RemoteService)

local PERIODE = 1.5

local PIERRE, BOIS = Color3.fromRGB(126, 120, 110), Color3.fromRGB(104, 78, 52)
local OR = Color3.fromRGB(232, 190, 96)

-- Pièces d'un repère : { largeur, hauteur, profondeur, x, z, couleur, penchée }.
local FORMES: { [string]: { { any } } } = {
	vue = { { 3, 1, 3, 0, 0, PIERRE }, { 2, 1, 2, 0, 0, PIERRE, 1 }, { 1, 1, 1, 0, 0, PIERRE, 2 } },
	ruine = { { 6, 3, 1, 0, -3, PIERRE }, { 1, 2, 4, -3, 0, PIERRE }, { 2, 1, 2, 2, 2, PIERRE } },
	tombe = { { 2, 1, 4, 0, 0, PIERRE }, { 2, 3, 0.6, 0, -2.4, PIERRE } },
	campement = {
		{ 3, 0.6, 0.8, 0, 0, BOIS },
		{ 0.8, 0.6, 3, 0, 0, BOIS, 1 },
		{ 1.5, 1.5, 1.5, 4, 0, BOIS },
		{ 1.5, 1.5, 1.5, -3, 3, BOIS },
	},
	secret = { { 1, 1, 1, 0, 0, OR } },
}

local DecouvertesService = {}

local sols: { [string]: number } = {}
local started = false

-- Hauteur du sol d'un lieu : le terrain, sinon la carte du continent (le terrain s'écrit autour des joueurs).
local function hauteurs(): { [string]: number }
	local out: { [string]: number } = {}
	if (ServerConfig.features :: any).terrainContinent ~= true then
		return out
	end
	local relief = CarteRelief.new((require :: any)(Shared.data.carte))
	for _, lieu in Data.lieux do
		out[lieu.id] = relief.height(lieu.x, lieu.z)
		task.wait()
	end
	return out
end

local function poser(folder: Instance, lieu: any, sol: number)
	local model = Instance.new("Model")
	model.Name = lieu.id
	local pieces: { { any } } = FORMES[lieu.genre] or {}
	for _, piece in pieces do
		local part = Instance.new("Part")
		part.Anchored = true
		part.CanCollide = false
		part.Size = Vector3.new(piece[1], piece[2], piece[3])
		local y = sol + piece[2] / 2 + (piece[7] or 0) * 0.9 - 0.2
		part.CFrame = CFrame.new(lieu.x + piece[4], y, lieu.z + piece[5])
		part.Color = piece[6]
		part.Material = if lieu.genre == "secret"
			then Enum.Material.Neon
			elseif piece[6] == BOIS then Enum.Material.Wood
			else Enum.Material.Slate
		part.Parent = model
	end
	model.Parent = folder
end

-- Vrai si la vraie mise en scène du lieu est posée (Carte.Lieux.<groupe>.Reperes.lieu_<id>).
local function misEnScene(id: string): boolean
	local carte = workspace:FindFirstChild("Carte")
	local lieux = carte and carte:FindFirstChild("Lieux")
	if lieux == nil then
		return false
	end
	for _, groupe in lieux:GetChildren() do
		local reperes = groupe:FindFirstChild("Reperes")
		if reperes ~= nil and reperes:FindFirstChild("lieu_" .. id) ~= nil then
			return true
		end
	end
	return false
end

-- Vrai si le joueur vient de trouver un lieu.
local function regarder(player: Player): boolean
	local character = player.Character
	local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
	local data = DataService.get(player)
	if root == nil or data == nil then
		return false
	end
	local at = root.Position
	local lieu = Decouvertes.lieuEn(at.X, at.Z)
	if lieu == nil then
		return false
	end
	local sol = sols[lieu.id]
	if sol == nil or math.abs(at.Y - sol) > Data.hauteur then
		return false
	end
	-- Noté puis payé, sans attente entre les deux.
	local ecus = Decouvertes.noter(data, lieu)
	if ecus == nil then
		return false
	end
	ProgressionService.grant(player, 0, ecus)
	if (ServerConfig.features :: any).experienceMetiers == true then
		local hub = (require :: any)(script.Parent.GameEvents)
		pcall(hub.emit, player, "placeDiscovered", { target = lieu.id })
	end
	RemoteService.push(player, "DecouverteAvis", { id = lieu.id, ecus = ecus })
	return true
end

local function etat(player: Player): any
	local data: any = DataService.get(player)
	if data == nil then
		return nil
	end
	return { trouvees = Decouvertes.liste(data), ecus = data.ecus }
end

-- `sol` : hauteurs imposées (tests). Sans elles, celles de la carte.
function DecouvertesService.start(sol: { [string]: number }?)
	if started or (ServerConfig.features :: any).decouvertes ~= true then
		return
	end
	started = true
	RemoteService.on("DecouvertesEtat", etat)
	task.spawn(function()
		sols = sol or hauteurs()
		local folder = Instance.new("Folder")
		folder.Name = "Decouvertes"
		for _, lieu in Data.lieux do
			local y = sols[lieu.id]
			if y ~= nil and not misEnScene(lieu.id) then
				poser(folder, lieu, y)
			end
		end
		folder.Parent = workspace
		while true do
			for _, player in Players:GetPlayers() do
				local ok, err = pcall(regarder :: any, player)
				if not ok then
					warn("[RobloxForge] DecouvertesService : " .. tostring(err))
				end
			end
			task.wait(PERIODE)
		end
	end)
end

return DecouvertesService
