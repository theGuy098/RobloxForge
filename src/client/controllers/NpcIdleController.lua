--!strict
-- Habitants vivants (drapeau `pnjVivants`) : gestes de métier complets et outils, par-dessus la pose de
-- NpcMarcheController. Ce module n'a pas de boucle : NpcMarcheController l'appelle juste après avoir posé le corps,
-- si bien qu'un seul contrôleur écrit les articulations. Le regard, la respiration et la marche restent chez lui.
-- Décisions : shared/logic/npc/Vivant.lua.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimVieData = require(Shared.data.AnimVieData)
local AnimDef = require(Shared.logic.combat.AnimDef)
local AnimVie = require(Shared.logic.AnimVie)
local Vivant = require(Shared.logic.npc.Vivant)
local HeldObjects = require(script.Parent.Parent.ui.HeldObjects)

export type Corps = {
	model: Model,
	trade: string,
	skirt: boolean,
	listening: boolean,
	weight: number, -- part de la marche
	greetStrength: number,
	gaze: number, -- degrés de pose, comme npc/Gestures
	joints: { [string]: any },
	variation: { offset: number },
}

type Etat = {
	id: string?,
	poids: number,
	sample: AnimDef.Sample,
	outils: { HeldObjects.Held },
}

local NpcIdleController = {}

local etats: { [Model]: Etat } = {}
local avecOutils = 0

-- Réglage de Roblox ou de l'application.
function NpcIdleController.reduit(): boolean
	local player = Players.LocalPlayer
	return GuiService.ReducedMotionEnabled
		or player:GetAttribute("ReducedMotion") == true
		or player:GetAttribute("Acces_reduceMotion") == true
end

local function ranger(etat: Etat)
	if #etat.outils > 0 then
		for _, outil in etat.outils do
			HeldObjects.destroy(outil)
		end
		table.clear(etat.outils)
		avecOutils -= 1
	end
end

-- L'habitant disparaît, sort de la zone ou de l'écran : ses outils partent avec lui.
function NpcIdleController.oublier(model: Model)
	local etat = etats[model]
	if etat ~= nil then
		ranger(etat)
		etats[model] = nil
	end
end

-- Mêle le geste du métier à la pose déjà écrite sur le corps.
function NpcIdleController.animer(corps: Corps, delta: number, now: number, distance: number)
	local model = corps.model
	local activite = model:GetAttribute("Activity")
	local id = Vivant.geste(corps.trade, if type(activite) == "string" then activite else nil)
	local etat = etats[model]
	if etat == nil then
		if id == nil then
			return
		end
		etat = { id = id, poids = 0, sample = {}, outils = {} } :: Etat
		etats[model] = etat
	end
	local actif = id ~= nil
		and id == etat.id
		and not corps.listening
		and corps.weight <= 0
		and corps.greetStrength < 0.05
		and distance <= Vivant.reglages.porteeGeste
	etat.poids = Vivant.poids(etat.poids, actif, delta)
	if etat.poids <= 0 then
		ranger(etat)
		if id ~= etat.id then
			etat.id = id
			table.clear(etat.sample)
		end
		return
	end
	local courant = etat.id :: string
	local clip = AnimVie.clip(courant) :: AnimVie.Clip
	local boucle = clip.boucle :: AnimVie.Def
	local t = (now + corps.variation.offset) % boucle.duration
	for nom, r in AnimDef.sample(boucle, t, etat.sample) do
		local joint = corps.joints[nom]
		-- Sous une jupe longue, les jambes du geste sortiraient du tissu.
		if joint ~= nil and not (corps.skirt and AnimVie.estJambe(nom)) then
			local cible = CFrame.new(r[4] or 0, r[5] or 0, r[6] or 0)
				* CFrame.fromEulerAnglesYXZ(math.rad(r[1]), math.rad(r[2]), math.rad(r[3]))
			if nom == "Neck" then
				-- La tête suit toujours le joueur proche (signe de NpcMarcheController.apply).
				cible = CFrame.Angles(0, -math.rad(corps.gaze), 0) * cible
			end
			joint.Transform = joint.Transform:Lerp(cible, etat.poids)
		end
	end
	-- Les outils paraissent quand les mains sont en place.
	if etat.poids < 0.8 then
		ranger(etat)
		return
	end
	local geste = AnimVieData.gestes[courant]
	if #etat.outils == 0 then
		if #geste.objets == 0 or avecOutils >= Vivant.reglages.maxOutils then
			return
		end
		for _, nom in geste.objets do
			table.insert(
				etat.outils,
				HeldObjects.create(AnimVieData.objets[nom], "pnj_" .. courant)
			)
		end
		avecOutils += 1
	end
	for _, outil in etat.outils do
		HeldObjects.update(outil, model, clip.complet.duration - boucle.duration + t, 0)
	end
end

return NpcIdleController
