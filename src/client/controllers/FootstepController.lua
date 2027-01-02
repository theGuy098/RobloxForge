--!strict
-- Bruits de pas du personnage local (côté client).
--
-- La cadence vient de shared/logic/FootstepPlan, la famille de sol et les variations de
-- shared/logic/Footsteps. Ce contrôleur ne fait que lire le Humanoid et jouer le son.
--
-- Sons : les identifiants logiques `step_<famille>_<1..4>` sont cherchés dans SfxCustom.sounds, la table
-- générée des sons déjà envoyés sur Roblox. Tant qu'aucun de ces identifiants n'existe, start() ne lance
-- rien et les pas Roblox restent en place. Le drapeau `footsteps` de ServerConfig.features reste à false.
--
-- Plafond : le nombre de pas simultanés est borné par Footsteps.maxConcurrent (8 sur ordinateur, 4 sur
-- mobile). Un pas refusé à cause du plafond est simplement sauté.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Footsteps = require(Shared.logic.Footsteps)
local FootstepPlan = require(Shared.logic.FootstepPlan)
local SfxCustom = require(Shared.data.SfxCustom)
local SonMixage = require(script.Parent.SonMixage)
local SfxData = require(Shared.data.SfxData)
local AudioAssets = require(Shared.data.AudioAssets)

local FootstepController = {}

-- Période de contrôle : assez courte pour que le pas tombe au bon moment, assez longue pour rester légère.
local TICK = 0.05
-- Vitesse de marche par défaut d'un Humanoid Roblox. Au-delà, le personnage est considéré comme en course.
local WALK_SPEED_DEFAULT = 16
-- Volume de base d'un pas, avant la variation déterministe et le mixage. Valeur de départ à régler à l'oreille.
local STEP_VOLUME = 0.5
-- Durée maximale d'un son de pas : filet de sécurité si l'événement Ended ne se déclenche jamais.
local MAX_STEP_SECONDS = 1.5

local localPlayer = Players.LocalPlayer
local mobile = false
local active = 0
local mixer: any = nil
local started = false
-- Tant que c'est vrai, la boucle des pas tourne ; stop() la termine.
local loopActive = false

-- Vrai si au moins un son de pas est renseigné dans les données : sinon inutile de démarrer la boucle.
local function hasStepSounds(): boolean
	for _, family in Footsteps.FAMILIES do
		for index = 1, 4 do
			local id = Footsteps.soundId(family, index - 1)
			if SfxCustom.sounds[id] ~= nil or AudioAssets.stepAsset(id) ~= nil then
				return true
			end
		end
	end
	return false
end

-- AudioMixController est facultatif : sans lui, le volume des effets du joueur s'applique directement.
local function loadMixer()
	local ok, module = pcall(function()
		return require(script.Parent.AudioMixController)
	end)
	if ok and type(module) == "table" then
		mixer = module
	end
end

-- Humanoid et racine du personnage local, ou nil si le personnage n'est pas prêt ou est mort.
local function probe(): (Humanoid?, BasePart?)
	local character = localPlayer.Character
	if character == nil then
		return nil, nil
	end
	local humanoid = character:FindFirstChildOfClass("Humanoid")
	local root = character:FindFirstChild("HumanoidRootPart")
	if humanoid and humanoid.Health > 0 and root and root:IsA("BasePart") then
		return humanoid, root
	end
	return nil, nil
end

-- Joue le pas `step` sur un matériau de la famille donnée, attaché à la racine du personnage.
local function playStep(root: BasePart, family: string, step: number)
	local id = Footsteps.soundId(family, step)
	local data = SfxCustom.sounds[id]
	local asset = if data then data.asset else AudioAssets.stepAsset(id)
	if asset == nil or not Footsteps.canStart(active, mobile) then
		return
	end

	-- Variation déterministe : même pas, mêmes facteurs, quel que soit le client.
	local variation = Footsteps.variation(tostring(localPlayer.UserId), step)
	active += 1

	local sound = Instance.new("Sound")
	sound.Name = id
	sound.SoundId = asset
	-- Bande de pas : on démarre à la région du son et on coupe à sa fin.
	local stepName = AudioAssets.stepName(id)
	local region = if data == nil and stepName then AudioAssets.region(stepName) else nil
	if region then
		sound.TimePosition = region.from
	end
	sound.PlaybackSpeed = variation.pitch

	-- Le groupe « Effects » applique déjà le réglage du joueur. Sans lui, on applique le réglage des effets ici.
	local routed = mixer ~= nil and mixer.routeSound(sound, "effects")
	local effects = if routed
		then 1
		else SfxData.volume(
			localPlayer:GetAttribute("VolumeEffets"),
			SfxData.defaults.VolumeEffets
		)
	sound.Volume = STEP_VOLUME * variation.volume * effects * SonMixage.factor("effects")
	sound.Parent = root

	local finished = false
	local function finish()
		if finished then
			return
		end
		finished = true
		active -= 1
		sound:Destroy()
	end
	sound.Ended:Connect(finish)
	task.delay(if region then region.to - region.from else MAX_STEP_SECONDS, finish)
	sound:Play()
end

-- Une itération : lit l'état du personnage, fait avancer la cadence et joue le pas s'il tombe.
local function tick(
	state: { elapsed: number, step: number },
	dt: number
): { elapsed: number, step: number }
	local humanoid, root = probe()
	if humanoid == nil or root == nil then
		return FootstepPlan.initial()
	end

	-- Vitesse horizontale seulement : une chute ou un saut ne sont pas des pas.
	local velocity = root.AssemblyLinearVelocity
	local speed = Vector3.new(velocity.X, 0, velocity.Z).Magnitude
	local running = humanoid.WalkSpeed > WALK_SPEED_DEFAULT
	local grounded = humanoid.FloorMaterial ~= Enum.Material.Air

	local nextState, played = FootstepPlan.advance(state, dt, speed, running, grounded)
	if played ~= nil then
		playStep(root, Footsteps.family(humanoid.FloorMaterial.Name), played)
	end
	return nextState
end

function FootstepController.start()
	if started then
		return
	end
	started = true
	loopActive = true

	if not hasStepSounds() then
		-- Aucun identifiant renseigné : rien à faire, les pas Roblox restent actifs.
		return
	end

	mobile = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
	loadMixer()

	task.spawn(function()
		local state = FootstepPlan.initial()
		while loopActive do
			local dt = task.wait(TICK)
			local ok, result = pcall(tick, state, dt)
			if ok then
				state = result
			else
				-- Une erreur de pas ne doit pas arrêter la boucle : on repart d'un état neutre.
				warn("[FootstepController] pas ignoré : " .. tostring(result))
				state = FootstepPlan.initial()
			end
		end
	end)
end

-- Arrête la boucle des pas (définitif). Les sons déjà lancés se détruisent d'eux-mêmes à leur fin.
function FootstepController.stop()
	loopActive = false
end

return FootstepController
