--!strict
-- Voyage libre côté client (drapeau `voyageLibre`) : demande les lieux ouverts, puis l'arrivée, sous un voile qui dit
-- « En route... » tant que le téléphone reçoit le décor. Le serveur choisit le sol et refuse ce qu'il veut.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Shared = game:GetService("ReplicatedStorage"):WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local LieuxVisite = require(Shared.data.carte.LieuxVisite)
local RemoteClient = require(script.Parent.Parent.controllers.RemoteClient)
local CarteTexte = require(script.Parent.CarteTexte)
local Theme = require(script.Parent.Theme)

export type Lieu = { id: string, fr: string, en: string, x: number, z: number }

local CarteVoyage = {}

-- Le serveur attend le sol 10 s, puis le décor 6 s au plus : au-delà de ce délai, la réponse ne viendra plus.
local ATTENTE_MAX = 20
local VOILE = 0.04 -- transparence du voile posé : le monde qui se charge ne se voit pas
local FONDU_ALLER, FONDU_RETOUR = 0.18, 0.45
-- Caméra à l'arrivée : derrière le joueur, un peu au-dessus (studs).
local RECUL, HAUTEUR = 13, 5

local RAISONS = { attente = true, eau = true, vide = true, inconnu = true, perso = true }

type Voile = { ecran: ScreenGui, fond: TextButton, titre: TextLabel, lieu: TextLabel }
local voile: Voile? = nil
local enVoyage = false

function CarteVoyage.permis(): boolean
	return ServerConfig.features.voyageLibre == true
end

function CarteVoyage.enCours(): boolean
	return enVoyage
end

-- Lieux que le serveur a trouvés dans la place, avec leur nom ; nil s'il n'a pas répondu.
function CarteVoyage.lieux(): { Lieu }?
	local ok, reponse = RemoteClient.invoke("VoyageLieux")
	if not ok or type(reponse) ~= "table" then
		return nil
	end
	local liste: { Lieu } = {}
	for _, recu in reponse do
		for _, nom in LieuxVisite do
			if nom.id == recu.id then
				table.insert(
					liste,
					{ id = nom.id, fr = nom.fr, en = nom.en, x = recu.x, z = recu.z }
				)
			end
		end
	end
	return liste
end

local function construire(): Voile
	if voile ~= nil then
		return voile
	end
	local ecran = Instance.new("ScreenGui")
	ecran.Name = "CarteVoyage"
	ecran.ResetOnSpawn = false
	ecran.ScreenInsets = Enum.ScreenInsets.None
	ecran.DisplayOrder = 60
	ecran.Enabled = false
	ecran.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")

	-- Un bouton : aucun appui ne passe à la carte ni au monde pendant le trajet.
	local fond = Instance.new("TextButton")
	fond.Name = "Voile"
	fond.Text = ""
	fond.AutoButtonColor = false
	fond.BackgroundColor3 = Theme.night.panel
	fond.BorderSizePixel = 0
	fond.Size = UDim2.fromScale(1, 1)
	fond.Parent = ecran

	local function ligne(nom: string, taille: number, couleur: Color3, y: number): TextLabel
		local texte = Theme.label(fond, "", taille, couleur)
		texte.Name = nom
		texte.AnchorPoint = Vector2.new(0.5, 0.5)
		texte.AutomaticSize = Enum.AutomaticSize.None
		texte.Position = UDim2.new(0.5, 0, 0.5, y)
		texte.Size = UDim2.new(0.7, 0, 0, 34)
		texte.TextXAlignment = Enum.TextXAlignment.Center
		texte.TextYAlignment = Enum.TextYAlignment.Center
		return texte
	end
	local titre = ligne("EnRoute", 28, Theme.gold.light, -18)
	titre.Font = Theme.fonts.title
	local neuf = {
		ecran = ecran,
		fond = fond,
		titre = titre,
		lieu = ligne("Lieu", 18, Theme.night.text, 20),
	}
	voile = neuf
	return neuf
end

-- Amène le voile à la transparence `vers` et attend la fin du fondu.
local function fondre(v: Voile, vers: number, duree: number)
	if GuiService.ReducedMotionEnabled then
		v.fond.BackgroundTransparency = vers
		v.titre.TextTransparency, v.lieu.TextTransparency = vers, vers
		return
	end
	local info = TweenInfo.new(duree, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(v.fond, info, { BackgroundTransparency = vers }):Play()
	TweenService:Create(v.titre, info, { TextTransparency = vers }):Play()
	TweenService:Create(v.lieu, info, { TextTransparency = vers }):Play()
	task.wait(duree)
end

-- La caméra se place derrière le joueur, face à ce que le serveur lui montre.
local function tournerCamera()
	local personnage = Players.LocalPlayer.Character
	local camera = Workspace.CurrentCamera
	if personnage == nil or camera == nil then
		return
	end
	local pose = personnage:GetPivot()
	local regard = Vector3.new(pose.LookVector.X, 0, pose.LookVector.Z)
	if regard.Magnitude > 0.1 then
		local oeil = pose.Position - regard.Unit * RECUL + Vector3.new(0, HAUTEUR, 0)
		camera.CFrame = CFrame.lookAt(oeil, pose.Position + Vector3.new(0, 2, 0))
	end
end

-- Emmène le joueur vers `id`, ou vers le point (x, z) si `id` est vide. Bloque jusqu'à la réponse. `arrive` ferme la
-- carte pendant que le voile est encore posé. Renvoie nil si tout va bien, sinon la clé du message à montrer.
function CarteVoyage.aller(id: string, x: number, z: number, nom: string, arrive: () -> ()): string?
	if enVoyage or not CarteVoyage.permis() then
		return nil
	end
	enVoyage = true
	local v = construire()
	v.fond.BackgroundTransparency = 1
	v.titre.Text, v.lieu.Text = CarteTexte.get("en_route"), nom
	v.titre.TextTransparency, v.lieu.TextTransparency = 1, 1
	v.ecran.Enabled = true

	local fini, ok = false, false
	local reponse: any = nil
	task.spawn(function()
		if id ~= "" then
			ok, reponse = RemoteClient.invoke("VoyageAller", id)
		else
			ok, reponse = RemoteClient.invoke("VoyageAller", "", x, z)
		end
		fini = true
	end)
	fondre(v, VOILE, FONDU_ALLER)
	local limite = os.clock() + ATTENTE_MAX
	while not fini and os.clock() < limite do
		task.wait()
	end

	local message: string? = nil
	if not fini or not ok or type(reponse) ~= "table" then
		message = "refus_panne"
	elseif not reponse.ok then
		message = if RAISONS[reponse.reason] then "refus_" .. reponse.reason else "refus_panne"
	end
	if message == nil then
		arrive()
		-- La position décidée par le serveur arrive une ou deux images après sa réponse.
		task.wait(0.15)
		tournerCamera()
	end
	fondre(v, 1, if message == nil then FONDU_RETOUR else FONDU_ALLER)
	v.ecran.Enabled = false
	enVoyage = false
	return message
end

return CarteVoyage
