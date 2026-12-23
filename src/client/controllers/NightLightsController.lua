--!strict
-- Fenêtres et lanternes du soir : de 17 h 30 à 7 h, les vitres (rôle « Glass ») et les lanternes (rôle
-- « Glow », ou petites pièces Neon des villes) prennent une teinte chaude, avec un fondu progressif
-- à l'allumage et à l'extinction. Quelques PointLight (8 au plus, 4 en qualité basse, sans ombre) éclairent
-- le sol autour du joueur.
--
-- Coût :
--   - un seul parcours du monde au démarrage, découpé en tranches (SCAN_CHUNK), puis DescendantAdded ;
--   - aucune connexion par pièce : les pièces détruites sont retirées au passage de la mise à jour ;
--   - mise à jour à 4 Hz, et seulement quand le niveau d'allumage change ; choix des lumières 1 fois/s.
--
-- L'heure vient de Lighting.ClockTime : le jour/nuit (AtmosphereController, drapeau dayNightWeather)
-- la fait avancer. Tant qu'elle reste à la valeur statique de jour, rien ne s'allume.

local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NightLights = require(Shared.logic.NightLights)
local Data = require(Shared.data.NightLightsData)
local QualityController = require(script.Parent.QualitySafe)

type Entry = {
	part: BasePart,
	kind: NightLights.Kind,
	color: Color3,
	material: Enum.Material,
	transparency: number,
	neon: boolean,
	dayColor: Color3,
	dayMaterial: Enum.Material,
}

type Slot = { light: PointLight, entry: Entry? }

-- Matériau mat d'une lanterne Neon hors de la nuit (la teinte vient de NightLightsData.DAY_GLOW_SHADE).
local DAY_GLOW_MATERIAL = Enum.Material.SmoothPlastic
-- Attente du décor au démarrage (secondes).
local WORLD_WAIT_SECONDS = 60

local NightLightsController = {}

local started = false
local entries: { Entry } = {}
-- Pièces suivies, avec leur entrée : une pièce revenue du streaming est le même objet, on la retrouve ici.
local known: { [BasePart]: Entry } = {}
local slots: { Slot } = {}
local connections: { RBXScriptConnection } = {}
local appliedLevel = 0
local accumulator = 0
local tickCount = 0
local scanToken = 0

local function toRgb(color: Color3): NightLights.RGB
	return { color.R * 255, color.G * 255, color.B * 255 }
end

local function fromRgb(rgb: NightLights.RGB): Color3
	return Color3.fromRGB(
		math.clamp(math.round(rgb[1]), 0, 255),
		math.clamp(math.round(rgb[2]), 0, 255),
		math.clamp(math.round(rgb[3]), 0, 255)
	)
end

-- Examine les ancêtres : (vrai si la pièce est un personnage ou un effet visuel, famille d'exclusion par nom).
local function inspectAncestors(part: BasePart): (boolean, string?)
	local exclusion = NightLights.exclusion(part.Name)
	local ancestor = part.Parent
	local depth = 0
	while ancestor ~= nil and ancestor ~= Workspace and depth < Data.MAX_ANCESTOR_DEPTH do
		if NightLights.isTransientName(ancestor.Name) then
			return true, exclusion
		end
		if ancestor:IsA("Model") and ancestor:FindFirstChildOfClass("Humanoid") ~= nil then
			return true, exclusion
		end
		exclusion = exclusion or NightLights.exclusion(ancestor.Name)
		ancestor = ancestor.Parent
		depth += 1
	end
	return false, exclusion
end

local function consider(instance: Instance)
	if #entries >= Data.MAX_PARTS or not instance:IsA("BasePart") or known[instance] then
		return
	end
	local size = instance.Size
	local role = instance:GetAttribute("Role")
	local kind = NightLights.classify(
		if type(role) == "string" then role else nil,
		instance.Material.Name,
		instance.Anchored,
		instance.Transparency,
		size.X * size.Y * size.Z
	)
	if kind == nil then
		return
	end
	local transient, exclusion = inspectAncestors(instance)
	if transient or not NightLights.allowed(kind :: NightLights.Kind, exclusion) then
		return
	end
	local wasNeon = instance.Material == Enum.Material.Neon
	local dayRgb = NightLights.dayColor(kind :: NightLights.Kind, toRgb(instance.Color), wasNeon)
	local entry: Entry = {
		part = instance,
		kind = kind :: NightLights.Kind,
		color = instance.Color,
		material = instance.Material,
		transparency = instance.Transparency,
		neon = false,
		dayColor = fromRgb(dayRgb),
		dayMaterial = if wasNeon and kind == "glow" then DAY_GLOW_MATERIAL else instance.Material,
	}
	table.insert(entries, entry)
	known[instance] = entry
end

-- Remet une pièce dans son état de jour.
local function restore(entry: Entry)
	local part = entry.part
	if part.Parent == nil then
		return
	end
	part.Color = entry.color
	part.Material = entry.material
	part.Transparency = entry.transparency
	entry.neon = false
end

local function applyEntry(entry: Entry, level: number)
	local part = entry.part
	local wantNeon = NightLights.useNeon(level)
	part.Color = fromRgb(NightLights.color(entry.kind, toRgb(entry.dayColor), level))
	part.Transparency = NightLights.transparency(entry.kind, entry.transparency, level)
	if
		wantNeon ~= entry.neon
		or part.Material ~= (if wantNeon then Enum.Material.Neon else entry.dayMaterial)
	then
		entry.neon = wantNeon
		part.Material = if wantNeon then Enum.Material.Neon else entry.dayMaterial
	end
end

-- Ticks entre deux purges des pièces sorties de la zone chargée (5 s avec TICK_SECONDS = 0,25) : sans elle, au plein
-- jour comme à la pleine nuit (niveau constant, donc pas d'applyAll), les pièces déchargées par le streaming
-- s'accumulent jusqu'à MAX_PARTS et plus aucune lanterne n'est enregistrée.
local PURGE_EVERY_TICKS = 20

-- Oublie les pièces qui ne sont plus dans le monde (déchargées ou détruites).
local function purge()
	for index = #entries, 1, -1 do
		local entry = entries[index]
		if entry.part.Parent == nil then
			known[entry.part] = nil
			table.remove(entries, index)
		end
	end
end

-- Écrit le niveau sur toutes les pièces suivies ; retire celles qui n'existent plus.
local function applyAll(level: number)
	for index = #entries, 1, -1 do
		local entry = entries[index]
		if entry.part.Parent == nil then
			known[entry.part] = nil
			table.remove(entries, index)
		else
			applyEntry(entry, level)
		end
	end
	appliedLevel = level
end

local function lightLimit(): number
	local player = Players.LocalPlayer
	local lowEffects = player ~= nil and player:GetAttribute("QualiteEffets") == "basse"
	local id: string? = nil
	if type((QualityController :: any).current) == "function" then
		id = (QualityController :: any).current()
	end
	return NightLights.maxLights(id, lowEffects)
end

local function ensureSlot(index: number): Slot
	local slot = slots[index]
	if slot ~= nil then
		return slot
	end
	local light = Instance.new("PointLight")
	light.Name = "LumiereDuSoir"
	light.Shadows = false
	light.Range = Data.LIGHT_RANGE
	light.Color = fromRgb(Data.LIGHT_COLOR)
	light.Brightness = 0
	light.Enabled = false
	local created: Slot = { light = light, entry = nil }
	slots[index] = created
	return created
end

local function releaseSlot(slot: Slot)
	slot.entry = nil
	slot.light.Enabled = false
	slot.light.Parent = nil
end

-- Choisit les pièces qui portent une lumière : les plus proches du joueur, sans dépasser le plafond.
local function refreshLights(level: number)
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	local limit = lightLimit()
	if level <= 0 or root == nil or not root:IsA("BasePart") then
		for _, slot in slots do
			releaseSlot(slot)
		end
		return
	end
	local held: { [Entry]: Slot } = {}
	for _, slot in slots do
		if slot.entry ~= nil then
			held[slot.entry] = slot
		end
	end
	local candidates: { NightLights.Candidate } = {}
	local byIndex: { Entry } = {}
	for _, entry in entries do
		if entry.part.Parent ~= nil then
			local position = entry.part.Position
			table.insert(candidates, {
				x = position.X,
				y = position.Y,
				z = position.Z,
				kind = entry.kind,
				sticky = held[entry] ~= nil,
			})
			table.insert(byIndex, entry)
		end
	end
	local origin = root.Position
	local picked = NightLights.pick(
		candidates,
		{ origin.X, origin.Y, origin.Z },
		limit,
		Data.LIGHT_MAX_DISTANCE,
		Data.LIGHT_MIN_SPACING
	)
	local chosen: { [Entry]: boolean } = {}
	for _, index in picked do
		chosen[byIndex[index]] = true
	end
	-- Libère les lumières qui ne sont plus retenues (ou au-delà du plafond de qualité).
	for index, slot in slots do
		if slot.entry ~= nil and (chosen[slot.entry] ~= true or index > limit) then
			releaseSlot(slot)
		end
	end
	-- Pose les nouvelles lumières sur des emplacements libres.
	local freeIndex = 1
	for _, index in picked do
		local entry = byIndex[index]
		if held[entry] == nil or held[entry].entry ~= entry then
			while freeIndex <= limit and ensureSlot(freeIndex).entry ~= nil do
				freeIndex += 1
			end
			if freeIndex > limit then
				break
			end
			local slot = ensureSlot(freeIndex)
			slot.entry = entry
			slot.light.Parent = entry.part
			slot.light.Enabled = true
		end
	end
	for _, slot in slots do
		if slot.entry ~= nil then
			slot.light.Brightness = NightLights.brightness(level)
		end
	end
end

local function step()
	local level = NightLights.level(Lighting.ClockTime)
	tickCount += 1
	if tickCount % PURGE_EVERY_TICKS == 0 then
		purge()
	end
	local changed = math.abs(level - appliedLevel) >= Data.LEVEL_EPSILON
		or (level == 0 and appliedLevel ~= 0)
		or (level == 1 and appliedLevel ~= 1)
	if changed then
		applyAll(level)
	end
	if level > 0 or changed then
		if tickCount % Data.LIGHT_REFRESH_TICKS == 0 or changed then
			refreshLights(level)
		end
	end
end

-- Parcours initial découpé en tranches pour ne jamais figer une image.
local function scan(token: number, root: Instance)
	local all = root:GetDescendants()
	local examined = 0
	for _, instance in all do
		if token ~= scanToken then
			return
		end
		consider(instance)
		examined += 1
		if examined % Data.SCAN_CHUNK == 0 then
			task.wait()
		end
	end
	-- Les pièces trouvées prennent tout de suite le niveau courant (look de jour compris).
	if token == scanToken then
		applyAll(appliedLevel)
	end
end

-- Suit le décor : pièces déjà là, puis celles qui arrivent (flux de la carte).
local function watch(token: number, world: Instance)
	table.insert(
		connections,
		world.DescendantAdded:Connect(function(instance)
			local existing = if instance:IsA("BasePart") then known[instance] else nil
			if existing ~= nil then
				-- Même pièce revenue du streaming : le serveur a remis ses réglages de jour, on réapplique le niveau.
				applyEntry(existing, appliedLevel)
				return
			end
			consider(instance)
			-- Une pièce qui arrive en pleine nuit s'allume avec les autres.
			local entry = entries[#entries]
			if entry ~= nil and entry.part == instance then
				applyEntry(entry, appliedLevel)
			end
		end)
	)
	scan(token, world)
end

function NightLightsController.start()
	if started then
		return
	end
	started = true
	scanToken += 1
	local token = scanToken
	task.spawn(function()
		-- Le décor seulement : monstres, coffres et effets vivent ailleurs dans Workspace et gardent leurs lueurs.
		local world = Workspace:WaitForChild("World", WORLD_WAIT_SECONDS)
		if world ~= nil and token == scanToken then
			watch(token, world)
		end
	end)
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			accumulator += dt
			if accumulator < Data.TICK_SECONDS then
				return
			end
			accumulator = 0
			step()
		end)
	)
end

-- Arrête tout : pièces remises de jour, lumières détruites, connexions coupées.
function NightLightsController.stop()
	if not started then
		return
	end
	started = false
	scanToken += 1
	for _, connection in connections do
		connection:Disconnect()
	end
	table.clear(connections)
	for _, entry in entries do
		restore(entry)
	end
	table.clear(entries)
	table.clear(known)
	for _, slot in slots do
		slot.light:Destroy()
	end
	table.clear(slots)
	appliedLevel = 0
	accumulator = 0
	tickCount = 0
end

-- Pour les tests et le diagnostic : niveau écrit sur les pièces et nombre de lumières allumées.
function NightLightsController.state(): (number, number, number)
	local lit = 0
	for _, slot in slots do
		if slot.entry ~= nil then
			lit += 1
		end
	end
	return appliedLevel, #entries, lit
end

return NightLightsController
