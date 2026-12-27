--!strict
-- Le corps du forgeron à l'écran : gestes, outils tenus, couleur du métal, étincelles et vapeur. Sert au joueur local et
-- à ceux qu'il voit travailler. Aucune règle de jeu : poses dans data/ForgeAnimData, réglages dans data/ForgeGestesData.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ForgeAnimData = require(Shared.data.ForgeAnimData)
local ForgeGestesData = require(Shared.data.ForgeGestesData)
local GestureTimeline = require(Shared.logic.GestureTimeline)
local HeldObjects = require(script.Parent.Parent.ui.HeldObjects)
local Theme = require(script.Parent.Parent.ui.Theme)
local SfxController = require(script.Parent.SfxController)
local VfxPool = require(script.Parent.VfxPool)
local AnimPlayer = require(script.Parent.combat.AnimPlayer)
local FxParticles = require(script.Parent.combat.FxParticles)

local ForgeScene = {}

ForgeScene.TAG = "forge"
local TAG = ForgeScene.TAG
local FADE = 0.16
-- Le métal prend et perd sa chaleur, jamais d'un coup (part par seconde).
local REFROIDIT = 0.035
-- Au-delà de cette lueur, le métal brille de lui-même.
local NEON = 0.5
local LUMIERE = 1.4

type Clip = {
	entree: GestureTimeline.Def,
	boucle: GestureTimeline.Def?,
	attente: GestureTimeline.Def,
}
type Outil = { held: HeldObjects.Held, objet: any, depuis: number }

export type Scene = {
	character: Model,
	own: boolean,
	calme: boolean,
	geste: string?,
	outils: { Outil },
	-- Chaleur affichée, chaleur visée et vitesse pour y aller (par seconde).
	chaleur: number,
	cible: number,
	vitesse: number,
	fumee: number, -- la lame fume jusqu'à cet instant
	prochaine: { [string]: number },
	jeton: number,
}

local clips: { [string]: Clip } = {}
local scenes: { [Model]: Scene } = {}
local connection: RBXScriptConnection? = nil

local function clipDe(id: string): Clip?
	local connu = clips[id]
	if connu ~= nil then
		return connu
	end
	local geste = ForgeAnimData.gestes[id]
	if geste == nil then
		return nil
	end
	local tout = GestureTimeline.compile({
		id = TAG .. "." .. id,
		duration = geste.duree,
		keys = geste.keys,
	})
	local clip: Clip
	if geste.boucle ~= nil then
		local entree, boucle = GestureTimeline.split(tout, geste.boucle)
		clip = { entree = entree, boucle = boucle, attente = GestureTimeline.breathe(entree) }
	else
		clip = { entree = tout, boucle = nil, attente = GestureTimeline.breathe(tout) }
	end
	clips[id] = clip
	return clip
end

-- Couleur et lueur du métal à cette chaleur (0 à 1).
local function couleur(chaleur: number): (Color3, number)
	local paliers = ForgeGestesData.couleurs
	for index = 2, #paliers do
		local bas, haut = paliers[index - 1], paliers[index]
		if chaleur <= haut.t or index == #paliers then
			local k = math.clamp((chaleur - bas.t) / (haut.t - bas.t), 0, 1)
			return Theme.rgb(bas.rgb):Lerp(Theme.rgb(haut.rgb), k),
				bas.lueur + (haut.lueur - bas.lueur) * k
		end
	end
	return Theme.rgb(paliers[1].rgb), 0
end

local function lacher(scene: Scene)
	for _, outil in scene.outils do
		HeldObjects.destroy(outil.held)
	end
	table.clear(scene.outils)
end

-- Garde les outils déjà en main, ajoute les nouveaux, range les autres.
local function prendre(scene: Scene, noms: { string })
	local gardes: { Outil } = {}
	for _, outil in scene.outils do
		local reste = false
		for _, nom in noms do
			reste = reste or ForgeAnimData.objets[nom] == outil.objet
		end
		if reste then
			table.insert(gardes, outil)
		else
			HeldObjects.destroy(outil.held)
		end
	end
	for _, nom in noms do
		local objet = ForgeAnimData.objets[nom]
		local present = false
		for _, outil in gardes do
			present = present or outil.objet == objet
		end
		if not present then
			table.insert(gardes, {
				held = HeldObjects.create(objet, "forge_" .. nom),
				objet = objet,
				depuis = os.clock(),
			})
		end
	end
	scene.outils = gardes
end

-- Milieu du métal à l'écran, pour poser les effets au bon endroit.
local function metal(scene: Scene): Vector3?
	for _, outil in scene.outils do
		for index, piece in outil.objet.parts do
			if piece.metal then
				return outil.held.parts[index].Position
			end
		end
	end
	return nil
end

local function son(scene: Scene, geste: string)
	local nom = ForgeGestesData.sons[geste]
	if nom ~= nil then
		pcall(SfxController.custom, nom, metal(scene), scene.own)
	end
end

local function bouffee(scene: Scene, sorte: string, position: Vector3)
	local reglage = ForgeGestesData.particules[sorte]
	if scene.calme or reglage == nil then
		return
	end
	local now = os.clock()
	if now < (scene.prochaine[sorte] or 0) then
		return
	end
	scene.prochaine[sorte] = now + reglage.intervalle * 0.5
	local teinte = couleur(math.max(0.6, scene.chaleur))
	if sorte == "etincelles" then
		FxParticles.burst("spark", reglage.nombre, {
			position = position,
			color = teinte,
			size = 0.16,
			life = reglage.vie,
			direction = Vector3.yAxis,
			speed = 11,
			spread = 70,
			gravity = 34,
			own = scene.own,
		})
	elseif sorte == "braises" then
		FxParticles.burst("mote", reglage.nombre, {
			position = position,
			color = teinte,
			size = 0.14,
			life = reglage.vie,
			direction = Vector3.yAxis,
			speed = 3,
			spread = 40,
			gravity = -2,
			own = scene.own,
		})
	else
		FxParticles.burst("dust", reglage.nombre, {
			position = position,
			color = Theme.night.text,
			size = if sorte == "vapeur" then 2.4 else 0.6,
			life = reglage.vie,
			opacity = if sorte == "vapeur" then 0.4 else 0.25,
			direction = Vector3.yAxis,
			speed = if sorte == "vapeur" then 5 else 1.5,
			spread = 28,
			gravity = if sorte == "vapeur" then -3 else 4,
			own = scene.own,
		})
	end
end

local function choc(scene: Scene, id: string)
	local position = metal(scene)
	son(scene, id)
	if position == nil then
		return
	end
	if id == "frapper" then
		bouffee(scene, "etincelles", position)
	elseif id == "chauffer" then
		bouffee(scene, "braises", position)
	elseif id == "finir" then
		bouffee(scene, "poussiere", position)
	elseif id == "tremper" then
		scene.cible, scene.vitesse = 0, 1.6
		scene.fumee = os.clock() + 1.6
	end
end

local function step(dt: number)
	local now = os.clock()
	for character, scene in scenes do
		if character.Parent == nil then
			ForgeScene.arreter(character)
			continue
		end
		if scene.chaleur < scene.cible then
			scene.chaleur = math.min(scene.cible, scene.chaleur + scene.vitesse * dt)
		elseif scene.chaleur > scene.cible then
			scene.chaleur = math.max(scene.cible, scene.chaleur - scene.vitesse * dt)
		end
		local teinte, lueur = couleur(scene.chaleur)
		for _, outil in scene.outils do
			HeldObjects.update(outil.held, character, now - outil.depuis, 0)
			for index, piece in outil.objet.parts do
				if piece.metal then
					local part = outil.held.parts[index]
					part.Color = teinte
					part.Material = if lueur > NEON then Enum.Material.Neon else Enum.Material.Metal
				end
			end
			local light = outil.held.light
			if light ~= nil then
				light.Color = teinte
				light.Brightness = LUMIERE * lueur
			end
		end
		if now < scene.fumee then
			local position = metal(scene)
			if position ~= nil then
				bouffee(scene, "vapeur", position)
			end
		end
	end
	if next(scenes) == nil and connection ~= nil then
		connection:Disconnect()
		connection = nil
	end
end

-- Commence (ou reprend) une scène pour ce personnage. `calme` : mouvements réduits, ni boucle ni particule.
function ForgeScene.ouvrir(character: Model, own: boolean, chaleur: number, calme: boolean): Scene
	ForgeScene.arreter(character)
	local scene: Scene = {
		character = character,
		own = own,
		calme = calme or VfxPool.reducedMotion(),
		geste = nil,
		outils = {},
		chaleur = chaleur,
		cible = chaleur,
		vitesse = REFROIDIT,
		fumee = 0,
		prochaine = {},
		jeton = 0,
	}
	scenes[character] = scene
	if connection == nil then
		-- Après la physique : les mains sont à leur place de cette image.
		connection = RunService.PreRender:Connect(step)
	end
	return scene
end

-- Chaleur visée par le métal, atteinte en `secondes`.
function ForgeScene.chauffer(scene: Scene, cible: number, secondes: number)
	scene.cible = cible
	scene.vitesse = math.abs(cible - scene.chaleur) / math.max(0.2, secondes)
end

-- Pose tenue en respirant, outils du geste en main : le joueur réfléchit.
function ForgeScene.attendre(scene: Scene, id: string)
	local clip = clipDe(id)
	if clip == nil then
		return
	end
	scene.jeton += 1
	local jeton = scene.jeton
	prendre(scene, ForgeAnimData.gestes[id].objets)
	scene.geste = id
	-- À la première pose, on y va par l'entrée du geste ; ensuite la respiration tourne.
	AnimPlayer.play(scene.character, clip.entree, {
		fade = FADE,
		tag = TAG,
		speed = if scene.calme then 4 else 1,
		onDone = function(interrupted: boolean)
			if not interrupted and scene.jeton == jeton and not scene.calme then
				AnimPlayer.play(scene.character, clip.attente, { fade = FADE, tag = TAG })
			end
		end,
	})
end

-- Joue UN tour du geste et rend la main à la fin du tour. Faux si le geste a été coupé.
function ForgeScene.tour(scene: Scene, id: string, vitesse: number): boolean
	local clip = clipDe(id)
	local geste = ForgeAnimData.gestes[id]
	if clip == nil or scenes[scene.character] ~= scene then
		return false
	end
	scene.jeton += 1
	local jeton = scene.jeton
	local impact = geste.impact
	if scene.calme then
		-- Une pose fixe, un seul effet : l'image change, rien ne s'agite.
		ForgeScene.attendre(scene, id)
		if impact ~= nil then
			choc(scene, id)
		end
		return true
	end
	prendre(scene, geste.objets)
	local boucle = clip.boucle or clip.entree
	if scene.geste ~= id and clip.boucle ~= nil then
		scene.geste = id
		AnimPlayer.play(
			scene.character,
			clip.entree,
			{ fade = FADE, tag = TAG, speed = vitesse, hold = true }
		)
		task.wait(clip.entree.duration / vitesse)
	end
	scene.geste = id
	if scene.jeton ~= jeton or scenes[scene.character] ~= scene then
		return false
	end
	-- La boucle est jouée une fois, puis sa dernière pose est tenue : le tour suivant repart d'elle.
	local une = table.clone(boucle)
	une.looped = false
	AnimPlayer.play(scene.character, une, {
		fade = if clip.boucle ~= nil then 0.04 else FADE,
		tag = TAG,
		speed = vitesse,
		hold = true,
	})
	if impact ~= nil then
		task.wait(impact / vitesse)
		if scene.jeton ~= jeton or scenes[scene.character] ~= scene then
			return false
		end
		choc(scene, id)
	end
	task.wait((boucle.duration - (impact or 0)) / vitesse)
	return scene.jeton == jeton and scenes[scene.character] == scene
end

function ForgeScene.active(character: Model): Scene?
	return scenes[character]
end

-- Range tout : outils, pose, effets.
function ForgeScene.arreter(character: Model)
	local scene = scenes[character]
	if scene == nil then
		return
	end
	scene.jeton += 1
	scenes[character] = nil
	lacher(scene)
	AnimPlayer.stop(character, FADE, TAG)
end

return ForgeScene
