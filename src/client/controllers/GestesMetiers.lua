--!strict
-- Gestes du joueur hors combat que GesteVieController ne lançait pas (drapeau `animMetiers`, avec `gestesVie`) :
-- boire, manger, mélanger une potion, parler à un habitant, encaisser une chute.
-- N'envoie et ne décide rien : il regarde ce que le serveur annonce, et joue le son à l'instant du choc.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ServerConfig = require(Shared.data.ServerConfig)
local AudioEvents = require(Shared.logic.AudioEvents)
local GesteMetier = require(Shared.logic.GesteMetier)
local CombatPulse = require(script.Parent.Parent.ui.CombatPulse)
local DialogueController = require(script.Parent.DialogueController)
local GesteVieController = require(script.Parent.GesteVieController)
local RemoteClient = require(script.Parent.RemoteClient)
local SfxController = require(script.Parent.SfxController)

local GestesMetiers = {}

local IMMOBILE = 0.1
local PARLER = { saluer_pnj = true, ecouter = true, repondre = true }

local demarre = false

-- Joue `geste` et son bruit au choc ; si le corps n'est pas libre, le bruit part tout de suite, comme avant.
function GestesMetiers.sonner(geste: string, son: string, options: GesteVieController.Options?)
	local function bruit()
		SfxController.action(son, nil, true)
	end
	local reglage: GesteVieController.Options = table.clone(options or {})
	reglage.surChoc = bruit
	if not GesteVieController.jouer(geste, reglage) then
		bruit()
	end
end

-- Sac ------------------------------------------------------------------------------------------------------------

local memoire = {}
local sac: any = nil
local dernier: any = nil

local function surSac(etat: any)
	if type(etat) ~= "table" then
		return
	end
	local avant, precedent = sac, dernier
	dernier = etat
	sac = etat.consumables
	-- Même lecture que les sons : un achat ou une vente n'est pas un geste.
	local nom = AudioEvents.reaction("CraftingChanged", etat, memoire)
	if nom == "objet.boire" then
		local id = GesteMetier.change(avant, sac, -1)
		if id ~= nil then
			local boit = GesteMetier.seBoit(id)
			GestesMetiers.sonner(
				GesteMetier.pourConsommable(id),
				if boit then "objet.boire" else "repas.manger"
			)
		end
	elseif nom == "artisanat.fait" then
		local id = GesteMetier.change(avant, sac, 1)
		if id ~= nil and GesteMetier.seBoit(id) then
			GestesMetiers.sonner("melanger", nom)
		else
			SfxController.action(nom, nil, true)
		end
	elseif nom == nil then
		local travail = GesteMetier.fabrique(precedent, etat)
		if travail ~= nil then
			GestesMetiers.sonner(travail.geste, travail.son)
		end
	end
end

-- Conversation ---------------------------------------------------------------------------------------------------

local interlocuteur: string? = nil
local replique: string? = nil

local function surReplique(view: DialogueController.View?)
	if view == nil then
		interlocuteur, replique = nil, nil
		if PARLER[GesteVieController.actuel() or ""] then
			GesteVieController.finir()
		end
		return
	end
	-- Un refus renvoie la même réplique : le corps continue d'écouter.
	if view.npcId == interlocuteur and view.text == replique then
		return
	end
	local debut = view.npcId ~= interlocuteur
	interlocuteur, replique = view.npcId, view.text
	GesteVieController.jouer(if debut then "saluer_pnj" else "repondre", { face = view.position })
end

-- Chute ----------------------------------------------------------------------------------------------------------

local function suivreChutes(corps: Model)
	local humanoid = corps:WaitForChild("Humanoid", 10)
	local root = corps:WaitForChild("HumanoidRootPart", 10)
	if humanoid == nil or root == nil then
		return
	end
	if not humanoid:IsA("Humanoid") or not root:IsA("BasePart") then
		return
	end
	local vitesse = 0
	local mesure: RBXScriptConnection? = nil
	humanoid.StateChanged:Connect(function(_: Enum.HumanoidStateType, etat: Enum.HumanoidStateType)
		if mesure ~= nil then
			mesure:Disconnect()
			mesure = nil
		end
		if etat == Enum.HumanoidStateType.Freefall then
			-- La dernière vitesse compte, pas la hauteur : un plané ou un téléport ne sont pas une chute.
			vitesse = 0
			mesure = RunService.Heartbeat:Connect(function()
				if root.AssemblyLinearVelocity.Y < -IMMOBILE then
					vitesse = -root.AssemblyLinearVelocity.Y
				end
			end)
		elseif etat == Enum.HumanoidStateType.Landed then
			local geste = GesteMetier.pourChute(vitesse)
			vitesse = 0
			-- Celui qui court ou se bat garde son élan : le geste ne retient jamais le joueur.
			if
				geste ~= nil
				and humanoid.MoveDirection.Magnitude <= IMMOBILE
				and not CombatPulse.active()
			then
				GesteVieController.jouer(geste)
			end
		end
	end)
	corps.Destroying:Connect(function()
		if mesure ~= nil then
			mesure:Disconnect()
		end
	end)
end

function GestesMetiers.start()
	if demarre or (ServerConfig.features :: any).gestesVie ~= true then
		return
	end
	demarre = true
	SfxController.confier(function(nom: string): boolean
		return GesteMetier.sonsConfies[nom] == true
	end)
	task.spawn(function()
		RemoteClient.listen("CraftingChanged", surSac)
		local ok, etat = RemoteClient.invoke("GetCraftingState")
		if ok and sac == nil then
			surSac(etat)
		end
	end)
	DialogueController.onNode(surReplique)
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(suivreChutes)
	if player.Character ~= nil then
		task.spawn(suivreChutes, player.Character)
	end
end

return GestesMetiers
