--!strict
-- Contrôleur client des montures et du planeur : touches, lecture de l'état et lancement de l'affichage
-- (monture/MontureAffichage). Aucune règle ici :
-- le client n'envoie qu'une intention (invoquer telle monture, descendre, ouvrir ou fermer le
-- planeur) et affiche ce que le serveur renvoie (remote MountChanged). Les appels sont protégés.
--
-- Touches : M invoque la première monture possédée, ou descend la monture en cours (ou annule son
-- invocation) ; G ouvre ou ferme le planeur. Points d'accroche avec MovementController : voir
-- docs/montures_integration.md.

local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")
local PageManager = require(script.Parent.Parent.ui.PageManager)
local MontureAffichage = require(script.Parent.monture.MontureAffichage)
local MovementController = require(script.Parent.MovementController)
local RemoteClient = require(script.Parent.RemoteClient)

export type MountState = {
	mounted: string?,
	summoning: string?,
	gliding: boolean,
	endurance: number,
	gliderEndurance: number,
	owned: { string },
}

local SUMMON_KEY = Enum.KeyCode.M
local GLIDER_KEY = Enum.KeyCode.G

local MountController = {}

local current: MountState = {
	mounted = nil,
	summoning = nil,
	gliding = false,
	endurance = 0,
	gliderEndurance = 0,
	owned = {},
}
local started = false

-- État reçu du serveur. Un champ absent ou de mauvais type retombe sur sa valeur neutre.
local function applyPayload(payload: any)
	if type(payload) ~= "table" then
		return
	end
	local owned: { string } = {}
	if type(payload.owned) == "table" then
		for _, mountId in payload.owned do
			if type(mountId) == "string" then
				table.insert(owned, mountId)
			end
		end
	end
	current = {
		mounted = if type(payload.mounted) == "string" then payload.mounted else nil,
		summoning = if type(payload.summoning) == "string" then payload.summoning else nil,
		gliding = payload.gliding == true,
		endurance = if type(payload.endurance) == "number" then payload.endurance else 0,
		gliderEndurance = if type(payload.gliderEndurance) == "number"
			then payload.gliderEndurance
			else 0,
		owned = owned,
	}
end

-- Appelle un remote de montures. Renvoie (ok, raison) ; « no_answer » si le serveur ne répond pas.
local function request(name: string, ...: any): (boolean, string?)
	local called, sent, response = pcall(RemoteClient.invoke, name, ...)
	if not called or not sent or type(response) ~= "table" then
		return false, "no_answer"
	end
	return response.ok == true, response.reason
end

-- État courant des montures, tel que renvoyé par le serveur. Lecture seule pour l'affichage : seul le
-- serveur décide de l'état.
function MountController.state(): MountState
	return current
end

-- Invoque une monture (la première possédée par défaut). La décision reste au serveur.
function MountController.summon(mountId: string?): (boolean, string?)
	local target = mountId or current.owned[1]
	if target == nil then
		return false, "no_mount"
	end
	return request("MountSummon", target)
end

function MountController.dismiss(): (boolean, string?)
	return request("MountDismiss")
end

function MountController.toggleGlider(): (boolean, string?)
	return request("GliderToggle")
end

local function onKey(input: InputObject, processed: boolean)
	if processed or PageManager.current() ~= nil then
		return
	end
	if input.KeyCode == SUMMON_KEY then
		-- Une invocation en cours ou une monture montée : la touche la descend (ou l'annule).
		if current.mounted ~= nil or current.summoning ~= nil then
			MountController.dismiss()
		else
			MountController.summon()
		end
	elseif input.KeyCode == GLIDER_KEY then
		MountController.toggleGlider()
	end
end

function MountController.start()
	assert(not started, "MountController already started")
	started = true

	local listening, connection = pcall(RemoteClient.listen, "MountChanged", applyPayload)
	if not listening or connection == nil then
		warn("[RobloxForge] MountController : remote MountChanged indisponible")
	end

	-- L'attribut `Gliding` est posé par le serveur (MountService) : on suit aussi ses changements, pour
	-- que l'affichage reste juste entre deux envois de MountChanged.
	local player = Players.LocalPlayer
	player:GetAttributeChangedSignal("Gliding"):Connect(function()
		current.gliding = player:GetAttribute("Gliding") == true
	end)

	-- Vitesse en selle : le serveur la donne, MovementController l'applique.
	local function pace()
		local speed = player:GetAttribute("MountPace")
		MovementController.ride(if type(speed) == "number" then speed else nil)
	end
	player:GetAttributeChangedSignal("MountPace"):Connect(pace)
	pace()

	MontureAffichage.start()
	UserInputService.InputBegan:Connect(onKey)
end

return MountController
