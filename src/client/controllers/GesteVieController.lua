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
	sansOutils: boolean?, -- l'objet est déjà montré par le jeu (éclat de l'ouverture)
	face: Vector3?, -- le joueur local se tourne vers ce point (gisement, foyer)
	muet: boolean?, -- les voisins enchaînent d'eux-mêmes : rien à leur redire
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
	assis: boolean, -- corps sur un vrai siège : haut du corps seulement
	face: Vector3?,
	tourne: number, -- temps qui reste pour se tourner (s)
	outilServeur: Instance?, -- outil soudé par le serveur, caché chez ce client tant que la scène montre le sien
	caches: { [BasePart]: number }, -- sa transparence d'avant
}

local TAG = "vie"
local PREFIXE = "vie_"
local FONDU = 0.12
local FONDU_BOUCLE = 0.05
-- Sous ce mouvement demandé, le joueur ne marche pas.
local IMMOBILE = 0.1
-- Un voisin n'envoie pas son MoveDirection : au-dessus de cette vitesse (studs/s), il marche.
local MARCHE_VOISIN = 4
-- Se tourner vers l'ouvrage (s).
local TOURNER = 0.18
-- Nom de l'outil que GatherBuilder.buildTool donne aux services de récolte et de pêche.
local OUTIL_SERVEUR = "OutilRecolte"
-- États où un corps debout garde ses pieds : une chute, un saut ou l'eau coupent le geste.
local AU_SOL = {
	[Enum.HumanoidStateType.Running] = true,
	[Enum.HumanoidStateType.RunningNoPhysics] = true,
	[Enum.HumanoidStateType.Landed] = true,
	[Enum.HumanoidStateType.GettingUp] = true,
}

local scenes: { [Model]: Scene } = {}
local demarre = false

local function ranger(character: Model)
	local scene = scenes[character]
	if scene ~= nil then
		scenes[character] = nil
		for _, outil in scene.outils do
			HeldObjects.destroy(outil)
		end
		for part, transparence in scene.caches do
			part.Transparency = transparence
		end
	end
end

-- Un seul outil à la main : celui du serveur s'efface tant que la scène tient le sien. Il peut arriver après elle.
local function cacherOutilServeur(character: Model, scene: Scene)
	if #scene.outils == 0 then
		return
	end
	local outil = character:FindFirstChild(OUTIL_SERVEUR)
	if outil == nil or outil == scene.outilServeur then
		return
	end
	scene.outilServeur = outil
	for _, part in outil:GetDescendants() do
		if part:IsA("BasePart") then
			scene.caches[part] = part.Transparency
			part.Transparency = 1
		end
	end
end

local function tourner(character: Model, scene: Scene, dt: number)
	local face = scene.face
	local root = character:FindFirstChild("HumanoidRootPart")
	if face == nil or scene.tourne <= 0 or root == nil or not root:IsA("BasePart") then
		return
	end
	local vers = Vector3.new(face.X, root.Position.Y, face.Z)
	if (vers - root.Position).Magnitude > 0.5 then
		local part = math.clamp(dt / scene.tourne, 0, 1)
		root.CFrame = root.CFrame:Lerp(CFrame.lookAt(root.Position, vers), part)
	end
	scene.tourne -= dt
end

-- Le corps du joueur s'il peut commencer un geste ; `geste.assise` : aussi sur un siège.
local function corpsLibre(geste: AnimVieData.Geste): Model?
	local corps = Players.LocalPlayer.Character
	local humanoid = corps and corps:FindFirstChildOfClass("Humanoid")
	if corps == nil or humanoid == nil or humanoid.Health <= 0 then
		return nil
	end
	local def, _, tag = AnimPlayer.current(corps)
	-- Un geste de la vie en remplace un autre (les temps de la pêche) ; tout autre mouvement garde la main.
	if def ~= nil and tag == TAG then
		return corps
	end
	if humanoid.Sit and geste.assise == true and def == nil then
		return corps
	end
	return (InterfaceGestures.free())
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
	local geste = AnimVieData.gestes[id]
	if not demarre or clip == nil or geste == nil then
		return false
	end
	local moi = reglage.character == nil or reglage.character == Players.LocalPlayer.Character
	local character = if moi then corpsLibre(geste) else reglage.character
	if character == nil then
		return false
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local assis = humanoid ~= nil and humanoid.Sit
	if assis then
		clip = if geste.assise == true then AnimVie.clipAssis(id) else nil
	end
	if clip == nil then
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
		assis = assis,
		face = if moi then reglage.face else nil,
		tourne = TOURNER,
		outilServeur = nil,
		caches = {},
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
	if moi and reglage.muet ~= true then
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
		-- Le corps se relève peut-être encore d'un geste fini : un coup coupe aussi ce retour.
		if qui ~= nil and couper then
			AnimPlayer.stop(qui, FONDU, TAG)
		end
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

-- Le corps ne peut plus tenir ce geste : il marche, tombe, nage, s'assoit ou se lève.
local function rompu(character: Model, scene: Scene): boolean
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	if humanoid == nil or humanoid.Sit ~= scene.assis then
		return true
	end
	if character ~= Players.LocalPlayer.Character then
		local root = character.PrimaryPart
		local vitesse = if root ~= nil then root.AssemblyLinearVelocity else Vector3.zero
		return not scene.courte and Vector3.new(vitesse.X, 0, vitesse.Z).Magnitude > MARCHE_VOISIN
	end
	if not scene.assis and not AU_SOL[humanoid:GetState()] then
		return true
	end
	-- Un pas du joueur arrête un geste long : jamais les pieds ne glissent dans une pose.
	return not scene.courte and humanoid.MoveDirection.Magnitude > IMMOBILE
end

local function pas(dt: number)
	for character, scene in scenes do
		local def, temps, tag = AnimPlayer.current(character)
		if character.Parent == nil or tag ~= TAG or def == nil then
			ranger(character)
			-- Coupé sans passer par `finir` (mort, eau, siège) : les voisins l'arrêtent aussi. Un autre mouvement
			-- s'annonce lui-même.
			if def == nil and character == Players.LocalPlayer.Character then
				InterfaceGestures.send("stop")
			end
			continue
		end
		local clip = scene.clip
		if rompu(character, scene) then
			GesteVieController.finir(character, true)
			continue
		end
		cacherOutilServeur(character, scene)
		tourner(character, scene, dt)
		-- Gestes qui se suivent (lancer puis attendre, ferrer puis tirer) : même enchaînement chez les voisins.
		local geste = AnimVieData.gestes[scene.id]
		if
			geste.vers ~= nil
			and geste.tenu ~= true
			and clip.boucle == nil
			and not scene.courte
			and temps >= def.duration
		then
			local suivant: Options = { muet = true }
			if character ~= Players.LocalPlayer.Character then
				suivant.character = character
			end
			GesteVieController.jouer(geste.vers, suivant)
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

-- La mort : le corps s'effondre et ne se relève pas ; chez chaque joueur, pour chaque corps (le serveur garde les
-- articulations entières, voir GestureService). La marque tire une fois : la lueur suit le même temps que la pose.
local function tomber(character: Model)
	local clip = AnimVie.clip("mort")
	if clip == nil then
		return
	end
	ranger(character)
	if
		not AnimPlayer.play(
			character,
			clip.complet,
			{ tag = PREFIXE .. "mort", hold = true, fade = 0.1 }
		)
	then
		return
	end
	local outils = {}
	for _, nom in AnimVieData.gestes.mort.objets do
		table.insert(outils, HeldObjects.create(AnimVieData.objets[nom], PREFIXE .. "mort"))
	end
	local t = 0
	local suivi: RBXScriptConnection
	suivi = RunService.PreRender:Connect(function(dt: number)
		t += dt
		if character.Parent == nil or t > clip.complet.duration then
			suivi:Disconnect()
			for _, outil in outils do
				HeldObjects.destroy(outil)
			end
			return
		end
		for _, outil in outils do
			HeldObjects.update(outil, character, t, 0)
		end
	end)
end

local function suivreCorps(player: Player)
	local function corps(character: Model, retour: boolean)
		local humanoid = character:WaitForChild("Humanoid", 10)
		if humanoid == nil or not humanoid:IsA("Humanoid") then
			return
		end
		humanoid.Died:Connect(function()
			tomber(character)
		end)
		if retour and player == Players.LocalPlayer then
			task.wait(0.5)
			GesteVieController.jouer("revenir")
		end
	end
	player.CharacterAdded:Connect(function(character: Model)
		corps(character, true)
	end)
	if player.Character ~= nil then
		task.spawn(corps, player.Character, false)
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
	CombatPulse.onDeath(function()
		GesteVieController.finir(nil, true)
	end)
	Players.PlayerAdded:Connect(suivreCorps)
	for _, player in Players:GetPlayers() do
		suivreCorps(player)
	end
	-- Après la physique : les mains sont à leur place de cette image.
	RunService.PreRender:Connect(pas)
	task.spawn(function()
		RemoteClient.listen("GesturePlayed", voisin)
	end)
end

return GesteVieController
