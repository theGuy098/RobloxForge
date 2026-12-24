--!strict
-- Affiche les nappes d'eau (étiquette EauNappe, posées par tools/eau/installer_eau.luau) près de la caméra seulement,
-- selon le palier de qualité. Une seule boucle lente pour toute l'eau : le mouvement vient de Beam.TextureSpeed, joué par
-- le moteur. Règle aussi la transparence de l'eau du terrain d'après le type d'eau le plus proche.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local EauData = require(Shared.data.EauData)
local QualityPresets = require(Shared.data.QualityPresets)
local Eau = require(Shared.logic.Eau)
local QualityController = require(script.Parent.QualitySafe)

type Bande = { beam: Beam, palier: number }
type Nappe = { piece: BasePart, bandes: { Bande }, genre: string, masque: number }

local EauController = {}

local nappes: { [Instance]: Nappe } = {}
local connections: { RBXScriptConnection } = {}
local boucle: thread? = nil

local function palier(): number
	local controller = QualityController :: any
	if type(controller.preset) == "function" then
		return table.find(QualityPresets.order, controller.preset().id) or #QualityPresets.order
	end
	return #QualityPresets.order
end

local function ajouter(instance: Instance)
	if not instance:IsA("BasePart") then
		return
	end
	local bandes: { Bande } = {}
	for _, enfant in instance:GetChildren() do
		if enfant:IsA("Beam") then
			table.insert(
				bandes,
				{ beam = enfant, palier = (enfant:GetAttribute("Palier") :: number?) or 1 }
			)
		end
	end
	nappes[instance] = {
		piece = instance,
		bandes = bandes,
		genre = tostring(instance:GetAttribute("TypeEau")),
		masque = -1,
	}
end

local function retirer(instance: Instance)
	nappes[instance] = nil
end

local function passage()
	local camera = Workspace.CurrentCamera
	if camera == nil then
		return
	end
	local oeil, rang = camera.CFrame.Position, palier()
	local proche, genre = math.huge, nil :: string?
	for _, nappe in nappes do
		local distance = (nappe.piece.Position - oeil).Magnitude
		if distance < proche then
			proche, genre = distance, nappe.genre
		end
		-- `masque` évite de réécrire les Beam quand rien ne change.
		local masque = if Eau.visible(distance, 1, rang, EauData.portees) then rang else 0
		if masque ~= nappe.masque then
			nappe.masque = masque
			for _, bande in nappe.bandes do
				bande.beam.Enabled = bande.palier <= masque
			end
		end
	end
	local reglage = if genre then EauData.types[genre] else nil
	local terrain = Workspace:FindFirstChildOfClass("Terrain")
	if reglage and terrain then
		local ecart = reglage.transparence - terrain.WaterTransparency
		if math.abs(ecart) > 0.01 then
			terrain.WaterTransparency += ecart * EauData.FONDU
		end
	end
end

function EauController.start()
	if boucle ~= nil then
		return
	end
	for _, instance in CollectionService:GetTagged(EauData.ETIQUETTE) do
		ajouter(instance)
	end
	table.insert(
		connections,
		CollectionService:GetInstanceAddedSignal(EauData.ETIQUETTE):Connect(ajouter)
	)
	table.insert(
		connections,
		CollectionService:GetInstanceRemovedSignal(EauData.ETIQUETTE):Connect(retirer)
	)
	boucle = task.spawn(function()
		while true do
			passage()
			task.wait(EauData.PERIODE)
		end
	end)
end

function EauController.stop()
	if boucle ~= nil then
		task.cancel(boucle)
		boucle = nil
	end
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	table.clear(nappes)
end

return EauController
