--!strict
-- « Game feel » des coups côté client : reçoit chaque coup par `onHit` et applique le profil calculé
-- par HitFeel et DamageNumbers (logique pure) :
--  * tremblement et roulis de la caméra, en multipliant son CFrame au rendu (après son suivi) ;
--  * arrêt sur image très bref de l'animation du seul joueur local ;
--  * halo temporaire sur la cible, au plus 8 à la fois ;
--  * son d'impact choisi selon la matière, via SfxController.combat ;
--  * chiffres de dégâts flottants, au plus 12 à la fois, dans un pool de BillboardGui.
-- Ce contrôleur ne s'abonne à aucun remote : il ne fait que recevoir les coups via `onHit`.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local ConfortLecture = require(Shared.logic.ConfortLecture)
local DamageNumbers = require(Shared.logic.DamageNumbers)
local HitFeel = require(Shared.logic.HitFeel)
local ServerConfig = require(Shared.data.ServerConfig)
local PlayerMomentsController = require(script.Parent.PlayerMomentsController)
local SfxController = require(script.Parent.SfxController)

export type HitInfo = {
	damage: number,
	maxHp: number?,
	isCrit: boolean?,
	killed: boolean?,
	blocked: boolean?,
	material: string?,
	position: Vector3?,
	isPlayerHurt: boolean?,
	own: boolean?, -- vrai si le joueur local est l'auteur du coup
	target: Instance?, -- modèle ou pièce touchée, pour le halo
}

type Slot = {
	anchor: BasePart,
	label: TextLabel,
	active: boolean,
	startedAt: number,
	amount: number,
	kind: string,
	critical: boolean,
	seed: number,
	base: Vector3,
}

local HitFeelController = {}

local localPlayer = Players.LocalPlayer

local HIGHLIGHT_LIMIT = 8 -- halos simultanés
local NUMBER_LIMIT = DamageNumbers.MAX_VISIBLE -- chiffres simultanés
local NUMBER_LIFE = 0.75 -- s, durée d'un chiffre (comme les chiffres d'impact existants)
local GROUP_WINDOW = 0.25 -- s, fenêtre de regroupement des petits chiffres
local GROUP_SMALL = 20 -- dégâts au plus égaux à cette valeur se regroupent
local SHAKE_RANGE = 30 -- studs : un coup d'un autre joueur, plus loin, ne secoue pas la caméra
-- Vitesse des animations pendant un arrêt sur image : presque figées, sans s'arrêter net.
local HITSTOP_SPEED = 0.1
local POOL_NAME = "HitFeelPool"

-- Coups encore actifs (tremblement, roulis, recul) et compteur pour des graines distinctes.
local entries: { HitFeel.Entry } = {}
local numberCount = 0
local started = false

local folder: Folder? = nil
local highlights: { Highlight } = {}
local highlightEnd: { [Highlight]: number } = {}
local slots: { Slot } = {}

-- Dossier des pièces et halos de la fonctionnalité, créé à la demande dans le Workspace.
local function poolFolder(): Folder
	if folder == nil then
		local created = Instance.new("Folder")
		created.Name = POOL_NAME
		created.Parent = Workspace
		folder = created
	end
	return folder :: Folder
end

-- Réduction de mouvement : réglage de l'application (attribut) ou réglage de Roblox.
local function reducedMotion(): boolean
	return localPlayer:GetAttribute("ReducedMotion") == true or GuiService.ReducedMotionEnabled
end

-- Vrai si `position` est assez près du joueur local pour qu'un coup le secoue.
local function nearLocal(position: Vector3): boolean
	local character = localPlayer.Character
	local root = if character then character:FindFirstChild("HumanoidRootPart") else nil
	if root and root:IsA("BasePart") then
		return (position - root.Position).Magnitude <= SHAKE_RANGE
	end
	return true
end

---------------------------------------------------------------------------------------------------
-- Tremblement de caméra

-- Appliqué au rendu, après le suivi de caméra (priorité Camera + 1) : on multiplie le CFrame au lieu
-- de le remplacer, donc la visée et la caméra décalée restent intactes.
local function applyShake()
	local camera = Workspace.CurrentCamera
	if camera == nil or #entries == 0 then
		return
	end
	local x, y, roll, recoil = HitFeel.combine(entries, os.clock())
	if x == 0 and y == 0 and roll == 0 and recoil == 0 then
		return
	end
	camera.CFrame *= CFrame.new(x, y, recoil) * CFrame.Angles(0, 0, math.rad(roll))
end

-- Retire les coups dont le tremblement et le recul sont finis.
local function pruneEntries(now: number)
	local kept: { HitFeel.Entry } = {}
	for _, entry in entries do
		if entry.expiresAt > now then
			table.insert(kept, entry)
		end
	end
	entries = kept
end

---------------------------------------------------------------------------------------------------
-- Arrêt sur image du joueur local

-- Pistes jouées au moment de l'arrêt, avec leur vitesse d'origine, pour les rétablir ensuite.
local frozen: { [AnimationTrack]: number }? = nil
local freezeUntil = 0

local function freezeLocal(duration: number)
	local character = localPlayer.Character
	local humanoid = if character then character:FindFirstChildOfClass("Humanoid") else nil
	local animator = if humanoid then humanoid:FindFirstChildOfClass("Animator") else nil
	if animator == nil then
		return
	end
	-- Un arrêt déjà en cours est prolongé, sans relire des vitesses déjà ralenties.
	if frozen == nil then
		local saved: { [AnimationTrack]: number } = {}
		for _, track in animator:GetPlayingAnimationTracks() do
			saved[track] = track.Speed
			track:AdjustSpeed(track.Speed * HITSTOP_SPEED)
		end
		frozen = saved
	end
	freezeUntil = math.max(freezeUntil, os.clock() + duration)
end

local function restoreLocal()
	local saved = frozen
	frozen = nil
	if saved == nil then
		return
	end
	for track, speed in saved do
		if track.IsPlaying then
			track:AdjustSpeed(speed)
		end
	end
end

---------------------------------------------------------------------------------------------------
-- Halo de la cible

local function flash(target: Instance, color: { number }, duration: number)
	if not (target:IsA("Model") or target:IsA("BasePart")) then
		return
	end
	local now = os.clock()
	local chosen: Highlight? = nil
	for _, highlight in highlights do
		if (highlightEnd[highlight] or 0) <= now then
			chosen = highlight
			break
		end
	end
	if chosen == nil and #highlights < HIGHLIGHT_LIMIT then
		local created = Instance.new("Highlight")
		created.Enabled = false
		created.Parent = poolFolder()
		table.insert(highlights, created)
		chosen = created
	end
	if chosen == nil then
		return
	end
	local highlight: Highlight = chosen
	local tint = Color3.fromRGB(color[1], color[2], color[3])
	highlight.Adornee = target
	highlight.FillColor = tint
	highlight.OutlineColor = tint
	highlight.FillTransparency = 0.5
	highlight.OutlineTransparency = 0
	highlight.Enabled = true
	local ending = now + duration
	highlightEnd[highlight] = ending
	-- Le halo ne s'éteint que si personne ne l'a repris entre-temps (jeton `ending`).
	task.delay(duration, function()
		if highlightEnd[highlight] == ending then
			highlightEnd[highlight] = nil
			highlight.Enabled = false
			highlight.Adornee = nil
		end
	end)
end

---------------------------------------------------------------------------------------------------
-- Chiffres de dégâts

local function createSlot(): Slot
	local anchor = Instance.new("Part")
	anchor.Name = "HitFeelAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Size = Vector3.one * 0.2
	anchor.Parent = poolFolder()

	local gui = Instance.new("BillboardGui")
	gui.Size = UDim2.fromOffset(140, 36)
	gui.AlwaysOnTop = true
	gui.Adornee = anchor
	gui.Parent = anchor

	local label = Instance.new("TextLabel")
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.Font = Enum.Font.FredokaOne
	label.TextStrokeTransparency = 0.25
	label.Parent = gui

	local slot: Slot = {
		anchor = anchor,
		label = label,
		active = false,
		startedAt = 0,
		amount = 0,
		kind = "physical",
		critical = false,
		seed = 0,
		base = Vector3.zero,
	}
	table.insert(slots, slot)
	return slot
end

-- Écrit le texte, la taille et la couleur d'un chiffre selon son montant courant.
local function paint(slot: Slot, maxHp: number)
	local rgb = DamageNumbers.color(slot.kind)
	local prefix = ""
	if (ServerConfig.features :: any).confortLecture == true then
		local mode = localPlayer:GetAttribute("Acces_colorblind")
		rgb = ConfortLecture.damageColor(mode, slot.kind) or rgb
		prefix = ConfortLecture.damagePrefix(mode, slot.kind)
	end
	slot.label.Text = prefix
		.. DamageNumbers.format(slot.amount)
		.. (if slot.critical then " !" else "")
	slot.label.TextSize = DamageNumbers.textSize(slot.amount, maxHp, slot.critical)
	slot.label.TextColor3 = Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

-- Emplacement d'un nouveau chiffre : un libre, sinon un nouveau si le pool n'est pas plein, sinon le
-- plus petit chiffre affiché, seulement s'il est plus petit que le nouveau : on garde les plus gros.
local function chooseSlot(amount: number): Slot?
	for _, slot in slots do
		if not slot.active then
			return slot
		end
	end
	if #slots < NUMBER_LIMIT then
		return createSlot()
	end
	local smallest: Slot? = nil
	for _, slot in slots do
		if slot.active and (smallest == nil or slot.amount < smallest.amount) then
			smallest = slot
		end
	end
	if smallest == nil or smallest.amount >= amount then
		return nil
	end
	return smallest
end

local function showNumber(
	position: Vector3,
	amount: number,
	kind: string,
	maxHp: number,
	critical: boolean
)
	local now = os.clock()
	numberCount += 1
	local seed = numberCount

	-- Un petit chiffre du même type, affiché il y a moins de 0,25 s, absorbe celui-ci.
	for _, slot in slots do
		if slot.active and slot.kind == kind and not slot.critical and not critical then
			local merged = DamageNumbers.group({
				{ amount = slot.amount, kind = kind, at = slot.startedAt, seed = slot.seed },
				{ amount = amount, kind = kind, at = now, seed = seed },
			}, GROUP_WINDOW, GROUP_SMALL)
			if #merged == 1 then
				slot.amount = merged[1].amount
				slot.startedAt = now
				paint(slot, maxHp)
				return
			end
		end
	end

	local slot = chooseSlot(amount)
	if slot == nil then
		return
	end
	-- Léger écart horizontal propre à chaque chiffre, pour qu'ils ne se superposent pas.
	local spread = (DamageNumbers.unit(seed) - 0.5) * 2.4
	slot.base = position + Vector3.new(spread, 1, 0)
	slot.active = true
	slot.startedAt = now
	slot.amount = amount
	slot.kind = kind
	slot.critical = critical
	slot.seed = seed
	slot.anchor.Position = slot.base
	paint(slot, maxHp)
end

-- Fait avancer les chiffres affichés et libère ceux dont la vie est finie.
local function moveNumbers(now: number)
	local camera = Workspace.CurrentCamera
	local right = if camera then camera.CFrame.RightVector else Vector3.xAxis
	for _, slot in slots do
		if not slot.active then
			continue
		end
		local progress = (now - slot.startedAt) / NUMBER_LIFE
		if progress >= 1 then
			slot.active = false
			slot.label.TextTransparency = 1
			slot.label.TextStrokeTransparency = 1
			continue
		end
		local dx, dy, alpha = DamageNumbers.offset(progress, slot.seed)
		slot.anchor.Position = slot.base + right * dx + Vector3.yAxis * dy
		slot.label.TextTransparency = 1 - alpha
		slot.label.TextStrokeTransparency = 0.25 + 0.75 * (1 - alpha)
	end
end

---------------------------------------------------------------------------------------------------
-- Boucles

local function update()
	local now = os.clock()
	pruneEntries(now)
	moveNumbers(now)
	if frozen ~= nil and now >= freezeUntil then
		restoreLocal()
	end
end

-- Reçoit un coup et applique son profil. Les champs absents sont traités comme inconnus (un coup
-- sans points de vie maximum reste « léger », sans erreur).
function HitFeelController.onHit(info: HitInfo)
	if type(info) ~= "table" or type(info.damage) ~= "number" then
		return
	end
	local now = os.clock()
	local hurt = info.isPlayerHurt == true
	local own = info.own == true or hurt
	local position = info.position
	local maxHp = if type(info.maxHp) == "number" then info.maxHp else 0
	local critical = info.isCrit == true

	local category = HitFeel.classify(
		info.damage,
		maxHp,
		critical,
		info.killed == true,
		info.blocked == true,
		hurt
	)
	local profile = HitFeel.profile(category, info.material, reducedMotion())
	-- Le recul et l'arrêt sur image ne concernent que le joueur local.
	if not hurt then
		profile.recoil = 0
	end
	if not own then
		profile.hitStop = 0
	end
	-- La secousse respecte le réglage VfxShake et ne s'applique qu'à proximité.
	local shakeOff = localPlayer:GetAttribute("VfxShake") == false
		or (not own and position ~= nil and not nearLocal(position))
	if shakeOff then
		profile.shake.amplitude = 0
		profile.shake.roll = 0
		profile.recoil = 0
	end

	local granted
	entries, granted = HitFeel.stack(entries, profile, now)
	if own and granted > 0 then
		freezeLocal(granted)
	end

	local target = info.target
	if target ~= nil then
		flash(target, profile.flash.color, profile.flash.duration)
	end
	if profile.sound ~= nil then
		SfxController.combat(profile.sound, position, own)
	end
	if position ~= nil and info.damage > 0 then
		local kind = if hurt then "taken" elseif critical then "critical" else "physical"
		showNumber(position, info.damage, kind, maxHp, critical)
		-- Éclat du coup critique donné par le joueur (jamais pour un critique reçu).
		if own and critical and not hurt then
			PlayerMomentsController.critical(position)
		end
	end
end

-- Branche les rendus une seule fois. À appeler après CombatController.start().
function HitFeelController.start()
	if started then
		return
	end
	started = true
	RunService:BindToRenderStep("HitFeelShake", Enum.RenderPriority.Camera.Value + 1, applyShake)
	RunService.Heartbeat:Connect(update)
end

return HitFeelController
