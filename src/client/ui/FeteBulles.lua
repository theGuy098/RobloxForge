--!strict
-- Les habitants parlent de la fête : de temps en temps, une bulle au-dessus d'un habitant proche, près d'une place
-- décorée (Workspace.FetesSaison). Purement local : rien n'est envoyé au serveur.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Strings = require(Shared.data.Strings)
local Textes = require(Shared.data.textes.Fetes)

local PAUSE = 14 -- s entre deux bulles
local DUREE = 6
local PRES = 45 -- studs entre le joueur et l'habitant

local FeteBulles = {}

local started = false

-- La fête dont une place décorée est assez près du joueur.
local function feteProche(at: Vector3): string?
	local racine = Workspace:FindFirstChild("FetesSaison")
	if racine == nil then
		return nil
	end
	for _, ville in racine:GetChildren() do
		local centre = ville:GetAttribute("Centre")
		if typeof(centre) == "Vector3" and (centre - at).Magnitude < 150 then
			return ville:GetAttribute("Fete") :: string?
		end
	end
	return nil
end

local function habitantProche(at: Vector3): BasePart?
	local dossier = Workspace:FindFirstChild("Npcs")
	if dossier == nil then
		return nil
	end
	local choix: { BasePart } = {}
	for _, npc in dossier:GetChildren() do
		local tete = npc:FindFirstChild("Head") or npc:FindFirstChild("HumanoidRootPart")
		if tete ~= nil and tete:IsA("BasePart") and (tete.Position - at).Magnitude < PRES then
			table.insert(choix, tete)
		end
	end
	return if #choix > 0 then choix[math.random(#choix)] else nil
end

local function parler(tete: BasePart, texte: string)
	local gui = Instance.new("BillboardGui")
	gui.Name = "FeteBulle"
	gui.Size = UDim2.fromOffset(190, 52)
	gui.StudsOffsetWorldSpace = Vector3.new(0, 3, 0)
	gui.MaxDistance = PRES
	gui.Adornee = tete
	local label = Instance.new("TextLabel")
	label.Size = UDim2.fromScale(1, 1)
	label.BackgroundColor3 = Color3.fromRGB(244, 237, 222)
	label.TextColor3 = Color3.fromRGB(52, 40, 28)
	label.Font = Enum.Font.GothamMedium
	label.TextSize = 13
	label.TextWrapped = true
	label.Text = texte
	label.Parent = gui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	task.delay(DUREE, function()
		gui:Destroy()
	end)
end

function FeteBulles.start()
	if started then
		return
	end
	started = true
	task.spawn(function()
		while true do
			task.wait(PAUSE)
			local character = Players.LocalPlayer.Character
			local root = character and character:FindFirstChild("HumanoidRootPart") :: BasePart?
			if root == nil then
				continue
			end
			local fete = feteProche(root.Position)
			local tete = if fete ~= nil then habitantProche(root.Position) else nil
			if tete ~= nil then
				local pack: { [string]: string } = if Strings.getLanguage() == "en"
					then Textes.en
					else Textes.fr
				parler(tete, pack[(fete :: string) .. "_rumeur"] or "")
			end
		end
	end)
end

return FeteBulles
