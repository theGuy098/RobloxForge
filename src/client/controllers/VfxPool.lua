--!strict
-- Réserve de pièces réutilisées par les indicateurs de zone et les mises en scène, avec une seule
-- boucle d'animation. Un « groupe » rend toutes ses pièces d'un coup à la fin de sa vie.

local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local VfxRules = require(ReplicatedStorage:WaitForChild("Shared").logic.VfxRules)

export type Group = {
	dead: boolean,
	expires: number,
	parts: { BasePart },
	-- `shape` : "Block", "Ball", "Cylinder" ou "Wedge". Nil si le budget est plein.
	part: (shape: string, color: Color3, transparency: number) -> BasePart?,
	tween: (delay: number, duration: number, step: (alpha: number) -> ()) -> (),
	release: () -> (),
}

type Job = { group: Group, start: number, duration: number, step: (alpha: number) -> () }

local MAX_PARKED = 160
-- Une pièce rangée reste dans le dossier, invisible et très haut : la reparenter à chaque coup
-- coûtait bien plus cher que la déplacer.
local AWAY = CFrame.new(0, 100000, 0)

local VfxPool = {}

---------------------------------------------------------------------------------------------------
-- Réduction de mouvement : réglage de Roblox ou attribut « ReducedMotion » posé par l'application.
-- Coupe les flashs, les teintes d'écran et les variations de champ de vision.

function VfxPool.reducedMotion(): boolean
	local player = Players.LocalPlayer
	return GuiService.ReducedMotionEnabled
		or (player ~= nil and player:GetAttribute("ReducedMotion") == true)
end

---------------------------------------------------------------------------------------------------
-- Comptabilité des particules vivantes (tous les ParticleEmitter des effets passent par ici).
-- Chaque émission réserve `count` particules jusqu'à la fin de leur vie estimée. Le plafond suit le
-- préréglage de qualité (VfxRules.particleCap) : 100 / 150 / 280 / 400.

type Reservation = { expires: number, count: number }

local reservations: { Reservation } = {}
local reservedLive = 0
-- Tant qu'aucun fournisseur n'est branché, le plafond prudent de la qualité « bas » s'applique.
local capProvider: (() -> number)? = nil
local DEFAULT_CAP = VfxRules.particleCap("bas")

-- `provider` renvoie le plafond courant (appelé à chaque réservation : le préréglage peut changer).
function VfxPool.setParticleCapProvider(provider: () -> number)
	capProvider = provider
end

function VfxPool.particleCap(): number
	local provider = capProvider
	if provider == nil then
		return DEFAULT_CAP
	end
	local ok, value = pcall(provider)
	return if ok and type(value) == "number" and value > 0 then value else DEFAULT_CAP
end

local function prune(now: number)
	for i = #reservations, 1, -1 do
		local entry = reservations[i]
		if entry.expires <= now then
			reservedLive -= entry.count
			table.remove(reservations, i)
		end
	end
end

-- Particules actuellement vivantes (estimation par durées de vie).
function VfxPool.liveParticles(): number
	prune(os.clock())
	return reservedLive
end

-- Demande `requested` particules vivant `life` secondes. Renvoie le nombre accordé (0 si le plafond
-- est atteint). `own` : effet du joueur local, qui garde une réserve (VfxRules.admitParticles).
function VfxPool.reserveParticles(requested: number, life: number, own: boolean): number
	local now = os.clock()
	prune(now)
	local granted = VfxRules.admitParticles(reservedLive, requested, VfxPool.particleCap(), own)
	if granted > 0 then
		reservedLive += granted
		table.insert(reservations, { expires = now + life, count = granted })
	end
	return granted
end

local parked: { [string]: { BasePart } } = {}
local shapes: { [BasePart]: string } = {}
local jobs: { Job } = {}
local groups: { Group } = {}
local live = 0
local budget = 400
local folder: Folder? = nil

function VfxPool.setBudget(parts: number)
	budget = parts
end

local function container(): Folder
	local current = folder
	if current == nil or current.Parent == nil then
		local created = Instance.new("Folder")
		created.Name = "VfxPool"
		created.Parent = Workspace
		folder = created
		return created
	end
	return current
end

function VfxPool.folder(): Folder
	return container()
end

local function create(shape: string): BasePart
	local part: BasePart
	if shape == "Wedge" then
		part = Instance.new("WedgePart")
	else
		local block = Instance.new("Part")
		if shape == "Ball" then
			block.Shape = Enum.PartType.Ball
		elseif shape == "Cylinder" then
			block.Shape = Enum.PartType.Cylinder
		end
		part = block
	end
	part.Name = "VfxPiece"
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	shapes[part] = shape
	return part
end

local function park(part: BasePart)
	local shape = shapes[part]
	if shape == nil then
		return
	end
	local list = parked[shape]
	if list == nil then
		list = {}
		parked[shape] = list
	end
	if #list < MAX_PARKED and part.Parent ~= nil then
		part:ClearAllChildren()
		part.Transparency = 1
		part.CFrame = AWAY
		table.insert(list, part)
	else
		shapes[part] = nil
		part:Destroy()
	end
end

-- `essential` : les indicateurs de zone passent même quand le budget est plein.
function VfxPool.group(life: number, essential: boolean?): Group
	local group = { dead = false, expires = os.clock() + life, parts = {} :: { BasePart } } :: any
	group.part = function(shape: string, color: Color3, transparency: number): BasePart?
		if group.dead or (not essential and live >= budget) then
			return nil
		end
		local list = parked[shape]
		local reused: BasePart? = if list then table.remove(list) else nil
		-- Une pièce détruite avec son dossier n'est plus réutilisable.
		while reused and reused.Parent == nil do
			shapes[reused] = nil
			reused = table.remove(list :: { BasePart })
		end
		local part: BasePart = reused or create(shape)
		part.Material = Enum.Material.Neon
		part.Color = color
		part.Transparency = transparency
		-- Placée sous la carte tant qu'elle n'est pas positionnée.
		part.Size = Vector3.new(0.2, 0.2, 0.2)
		part.CFrame = CFrame.new(0, -500, 0)
		if part.Parent == nil then
			part.Parent = container()
		end
		live += 1
		table.insert(group.parts, part)
		return part
	end
	group.tween = function(delay: number, duration: number, step: (alpha: number) -> ())
		table.insert(jobs, {
			group = group,
			start = os.clock() + delay,
			duration = math.max(0.01, duration),
			step = step,
		})
	end
	group.release = function()
		if group.dead then
			return
		end
		group.dead = true
		for _, part in group.parts do
			live -= 1
			park(part)
		end
		table.clear(group.parts)
	end
	table.insert(groups, group)
	return group
end

RunService.RenderStepped:Connect(function()
	local now = os.clock()
	-- Les tâches ajoutées pendant la boucle seront traitées à l'image suivante.
	for i = #jobs, 1, -1 do
		local job = jobs[i]
		if job.group.dead then
			table.remove(jobs, i)
		elseif now >= job.start then
			local alpha = math.min(1, (now - job.start) / job.duration)
			local ok, err = pcall(job.step :: any, alpha)
			if not ok then
				warn(`[RobloxForge] animation d'effet : {err}`)
			end
			if not ok or alpha >= 1 then
				table.remove(jobs, i)
			end
		end
	end
	for i = #groups, 1, -1 do
		local group = groups[i]
		if group.dead or now >= group.expires then
			group.release()
			table.remove(groups, i)
		end
	end
end)

return VfxPool
