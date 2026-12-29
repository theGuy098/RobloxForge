--!strict
-- Joue les gestes de la vie (data/AnimVieData) sur un personnage : longue ou courte, outils en main, retour au repos.
-- Un geste ne bloque jamais rien et n'annonce rien au serveur, sauf son nom pour les joueurs proches (PlayGesture).
-- Tant que `start` n'est pas appelé (drapeau « gestesVie »), chaque appel répond false et ne fait rien.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local AnimVieData = require(Shared.data.AnimVieData)
local AnimVie = require(Shared.logic.AnimVie)
local GestureTimeline = require(Shared.logic.GestureTimeline)
local ui = script.Parent.Parent.ui
local CombatPulse = require(ui.CombatPulse)
local HeldObjects = require(ui.HeldObjects)
local AnimPlayer = require(script.Parent.combat.AnimPlayer)
local InterfaceGestures = require(script.Parent.InterfaceGestures)
local RemoteClient = require(script.Parent.RemoteClient)

local GesteVieController = {}

export type Options = {
	character: Model?, -- défaut : le joueur local
	duree: number?, -- durée à remplir (récolte, cuisson) : tours entiers, puis retour au repos
	tours: number?, -- nombre de tours ; absent : la boucle dure jusqu'à `finir`
	surChoc: (() -> ())?, -- à chaque choc : son, éclats
	sansOutils: boolean?, -- l'objet est déjà montré par le jeu (canne du serveur, éclat de l'ouverture)
}

type Scene = {
	id: string,
	clip: AnimVie.Clip,
	courte: boolean,
	outils: { HeldObjects.Held },
	chocs: { number },
	dernier: number, -- instant de lecture déjà vu
	tours: number?,
	surChoc: (() -> ())?,
}

local TAG = "vie"
local PREFIXE = "vie_"
local FONDU = 0.12
local FONDU_BOUCLE = 0.05
-- Sous ce mouvement demandé, le joueur ne marche pas.
local IMMOBILE = 0.1

local scenes: { [Model]: Scene } = {}
local demarre = false

local function ranger(character: Model)
	local scene = scenes[character]
	if scene ~= nil then
		scenes[character] = nil
		for _, outil in scene.outils do
			HeldObjects.destroy(outil)
		end
	end
end

local function brefPour(character: Model, moi: boolean): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	return GestureTimeline.choose(true, {
		now = os.clock(),
		inCombat = moi and CombatPulse.active(),
		reduced = GuiService.ReducedMotionEnabled,
		moving = humanoid ~= nil and humanoid.MoveDirection.Magnitude > IMMOBILE,
		free = true,
	}, {}) == "short"
end

-- Commence un geste. Faux si le corps n'est pas libre : l'action du jeu continue de toute façon, sans geste.
function GesteVieController.jouer(id: string, options: Options?): boolean
	local reglage: Options = options or {}
	local clip = AnimVie.clip(id)
	local moi = reglage.character == nil or reglage.character == Players.LocalPlayer.Character
	local character = reglage.character
	if moi then
		-- Un geste de la vie en remplace un autre (les temps de la pêche) ; tout autre mouvement garde la main.
		local corps = Players.LocalPlayer.Character
		character = if corps ~= nil and scenes[corps] ~= nil
			then corps
			else (InterfaceGestures.free())
	end
	if not demarre or clip == nil or character == nil then
		return false
	end
	local courte = brefPour(character, moi)
	local tours, vitesse = reglage.tours, 1
	if reglage.duree ~= nil then
		local plan = AnimVie.plan(id, reglage.duree)
		if plan ~= nil then
			tours, vitesse = plan.tours, plan.vitesse
		end
	end
	ranger(character)
	local premier = if courte then clip.courte else (clip.entree or clip.boucle) :: AnimVie.Def
	local boucle = clip.boucle
	local geste = AnimVieData.gestes[id]
	-- Un corps assis ou couché reste dans sa boucle même en version courte ; les autres ne donnent qu'un coup.
	local suite = if boucle ~= nil
			and premier ~= boucle
			and (not courte or geste.entier)
		then boucle
		else nil
	local joue = AnimPlayer.play(character, premier, {
		fade = FONDU,
		tag = TAG,
		speed = if courte then 1 else vitesse,
		hold = geste.tenu == true or geste.vers ~= nil or suite ~= nil,
	})
	if not joue then
		return false
	end
	local chocs: { number } = {}
	if clip.impact ~= nil then
		chocs = { clip.impact }
		local autres: { number } = geste.autres or {}
		for _, autre in autres do
			table.insert(chocs, autre)
		end
	end
	local outils = {}
	if not courte and not reglage.sansOutils then
		for _, nom in geste.objets do
			table.insert(outils, HeldObjects.create(AnimVieData.objets[nom], PREFIXE .. id))
		end
	end
	scenes[character] = {
		id = id,
		clip = clip,
		courte = courte,
		outils = outils,
		chocs = chocs,
		dernier = -1,
		tours = tours,
		surChoc = reglage.surChoc,
	}
	if suite ~= nil then
		task.delay(premier.duration / (if courte then 1 else vitesse), function()
			local scene = scenes[character]
			local def, _, tag = AnimPlayer.current(character)
			if scene ~= nil and scene.clip == clip and tag == TAG and def == premier then
				scene.dernier = -1
				AnimPlayer.play(
					character,
					suite,
					{ fade = FONDU_BOUCLE, tag = TAG, speed = vitesse }
				)
			end
		end)
	end
	if moi then
		InterfaceGestures.send(PREFIXE .. id)
	end
	return true
end

-- Geste en cours de ce personnage.
function GesteVieController.actuel(character: Model?): string?
	local qui = character or Players.LocalPlayer.Character
	local scene = if qui ~= nil then scenes[qui] else nil
	return if scene ~= nil then scene.id else nil
end

-- Fin normale : le corps se relève par le chemin inverse. `couper` : tout de suite (coup reçu, fuite).
function GesteVieController.finir(character: Model?, couper: boolean?)
	local qui = character or Players.LocalPlayer.Character
	local scene = if qui ~= nil then scenes[qui] else nil
	if qui == nil or scene == nil then
		return
	end
	ranger(qui)
	local _, _, tag = AnimPlayer.current(qui)
	local sortie = scene.clip.sortie
	if tag == TAG then
		if sortie ~= nil and not couper and not scene.courte then
			AnimPlayer.play(qui, sortie, { fade = FONDU, tag = TAG })
		else
			AnimPlayer.stop(qui, if couper then FONDU else FONDU * 2, TAG)
		end
	end
	if qui == Players.LocalPlayer.Character then
		InterfaceGestures.send("stop")
	end
end

local function pas()
	for character, scene in scenes do
		local def, temps, tag = AnimPlayer.current(character)
		if character.Parent == nil or tag ~= TAG or def == nil then
			ranger(character)
			continue
		end
		local clip = scene.clip
		local humanoid = character:FindFirstChildOfClass("Humanoid")
		-- Un pas du joueur arrête un geste long : jamais les pieds ne glissent dans une pose.
		if
			not scene.courte
			and character == Players.LocalPlayer.Character
			and humanoid ~= nil
			and humanoid.MoveDirection.Magnitude > IMMOBILE
		then
			GesteVieController.finir(character, true)
			continue
		end
		local boucle = clip.boucle
		local enBoucle = boucle ~= nil and def == boucle
		-- Instant dans le geste complet : l'outil suit le même temps que la pose.
		local t = temps
		if enBoucle and boucle ~= nil then
			t = clip.complet.duration - boucle.duration + temps % boucle.duration
		end
		for _, outil in scene.outils do
			HeldObjects.update(outil, character, t, 0)
		end
		if scene.surChoc ~= nil then
			local chocs: { number } = scene.chocs
			if scene.courte then
				chocs = { clip.impactCourt or 0 }
			end
			for _, choc in chocs do
				local periode = if enBoucle and boucle ~= nil then boucle.duration else math.huge
				local actif = scene.courte or enBoucle or boucle == nil
				local tour = if periode < math.huge
					then math.floor(temps / periode) * periode
					else 0
				if actif and temps >= tour + choc and scene.dernier < tour + choc then
					task.spawn(scene.surChoc)
				end
			end
		end
		scene.dernier = temps
		local tours = scene.tours
		if tours ~= nil and enBoucle and boucle ~= nil and temps >= tours * boucle.duration then
			GesteVieController.finir(character)
		end
	end
end

-- Ce que fait un autre joueur, relayé par le serveur.
local function voisin(payload: any)
	if
		type(payload) ~= "table"
		or type(payload.userId) ~= "number"
		or type(payload.id) ~= "string"
	then
		return
	end
	local player = Players:GetPlayerByUserId(payload.userId)
	local character = player and player.Character
	if character == nil or player == Players.LocalPlayer then
		return
	end
	if payload.id == "stop" then
		GesteVieController.finir(character)
	elseif string.sub(payload.id, 1, #PREFIXE) == PREFIXE then
		GesteVieController.jouer(string.sub(payload.id, #PREFIXE + 1), { character = character })
	end
end

function GesteVieController.start()
	if demarre then
		return
	end
	demarre = true
	AnimPlayer.start()
	CombatPulse.start()
	CombatPulse.onHit(function()
		GesteVieController.finir(nil, true)
	end)
	-- Après la physique : les mains sont à leur place de cette image.
	RunService.PreRender:Connect(pas)
	task.spawn(function()
		RemoteClient.listen("GesturePlayed", voisin)
	end)
end

return GesteVieController
