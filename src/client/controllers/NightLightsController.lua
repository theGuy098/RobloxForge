--!strict
-- Fenêtres et lanternes du soir : du couchant au matin, les vitres (rôle « Glass ») et les lanternes (rôle
-- « Glow », ou petites pièces Neon des villes) prennent une teinte chaude, avec un fondu progressif
-- à l'allumage et à l'extinction. Quelques PointLight (8 au plus, 4 en qualité basse) éclairent autour du joueur.
-- Lieux de la carte (Workspace.Carte) : les maisons s'allument une à une, vitres et lampes ensemble ; les lampes sont
-- les attaches « PointCarte » du manifeste. Celles d'intérieur brûlent aussi le jour ; les plus proches (2 sur
-- téléphone, 3 sinon) portent une ombre, et les feux vacillent.
--
-- Coût :
--   - un seul parcours du monde au démarrage, découpé en tranches (SCAN_CHUNK), puis DescendantAdded ;
--   - aucune connexion par pièce : les pièces détruites sont retirées au passage de la mise à jour ;
--   - mise à jour à 4 Hz, et seulement quand le niveau d'allumage peut changer (fondus, pièces neuves) ; choix des
--     lumières 1 fois/s ;
--   - la liste est traitée par tranches (APPLY_CHUNK pièces par image), jamais d'un seul coup.
--
-- L'heure vient de Lighting.ClockTime : le jour/nuit (AtmosphereController, drapeau dayNightWeather)
-- la fait avancer. Tant qu'elle reste à la valeur statique de jour, rien ne s'allume.

local CollectionService = game:GetService("CollectionService")
local Lighting = game:GetService("Lighting")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local NightLights = require(Shared.logic.NightLights)
local Data = require(Shared.data.NightLightsData)
local QualityController = require(script.Parent.QualitySafe)
local VfxPool = require(script.Parent.VfxPool)

-- Ce qui peut porter une PointLight : une pièce de l'ancien monde, ou une attache de la carte.
type Source = {
	holder: Instance,
	kind: NightLights.Kind,
	turn: number?,
	range: number,
	brightness: number,
	color: Color3,
	indoor: boolean,
	fire: boolean,
	reach: number,
}

type Entry = {
	part: BasePart,
	kind: NightLights.Kind,
	color: Color3,
	material: Enum.Material,
	transparency: number,
	neon: boolean,
	dayColor: Color3,
	dayMaterial: Enum.Material,
	turn: number?,
	applied: number,
}

-- `gain` : montée douce d'une lampe qui vient d'être choisie.
type Slot = { light: PointLight, source: Source?, gain: number }
type Root = { instance: Instance, map: boolean }

-- Matériau mat d'une lanterne Neon hors de la nuit (la teinte vient de NightLightsData.DAY_GLOW_SHADE).
local DAY_GLOW_MATERIAL = Enum.Material.SmoothPlastic
-- Attente du décor au démarrage (secondes).
local WORLD_WAIT_SECONDS = 60
-- Pièces mises à jour par image : la liste pleine (Data.MAX_PARTS) passe en quelques images.
local APPLY_CHUNK = 100

local NightLightsController = {}

local started = false
local entries: { Entry } = {}
-- Pièces suivies, avec leur entrée : une pièce revenue du streaming est le même objet, on la retrouve ici.
local known: { [BasePart]: Entry } = {}
local sources: { [Instance]: Source } = {}
local slots: { Slot } = {}
-- Lumières posées en dur dans la place, éteintes tant que ce contrôleur tourne.
local statics: { [PointLight]: boolean } = {}
local connections: { RBXScriptConnection } = {}
local appliedLevel = 0
local accumulator = 0
local tickCount = 0
-- Prochaine pièce du passage en cours (parcours de la fin vers le début) ; 0 : aucun passage.
local cursor = 0
-- Heure du dernier passage commencé ; nil : des pièces neuves attendent le leur.
local passHour: number? = nil
local scanToken = 0
local clock = 0
local flickerClock = 0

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

local function positionOf(source: Source): Vector3
	local holder = source.holder
	if holder:IsA("Attachment") then
		return holder.WorldPosition
	end
	return (holder :: BasePart).Position
end

-- Maison (enfant direct du village) qui porte `instance`, et vrai si l'on est dans un de ses intérieurs.
local function houseOf(instance: Instance, root: Instance): (Instance?, boolean)
	local current: Instance? = instance
	local inside = false
	while current ~= nil and current.Parent ~= root do
		inside = inside or CollectionService:HasTag(current, Data.INTERIOR_TAG)
		current = current.Parent
	end
	return current, inside
end

local function considerLamp(attachment: Attachment, root: Root)
	if
		not root.map
		or sources[attachment] ~= nil
		or not Data.LAMP_NAMES[attachment.Name]
		or not CollectionService:HasTag(attachment, Data.LAMP_TAG)
	then
		return
	end
	local range, intensity = attachment:GetAttribute("Portee"), attachment:GetAttribute("Intensite")
	local color = attachment:GetAttribute("Couleur")
	if type(range) ~= "number" or type(intensity) ~= "number" or typeof(color) ~= "Color3" then
		return
	end
	local house = houseOf(attachment, root.instance)
	local lamp = NightLights.lamp(range, intensity, color.G * 255)
	sources[attachment] = {
		holder = attachment,
		kind = "glow",
		turn = NightLights.turn(if house then house.Name else attachment.Name),
		range = lamp.range,
		brightness = lamp.brightness,
		color = if lamp.indoor
			then color:Lerp(fromRgb(Data.INDOOR_CREAM), Data.INDOOR_CREAM_MIX)
			else color,
		indoor = lamp.indoor,
		fire = lamp.fire,
		reach = Data.LAMP_MAX_DISTANCE,
	}
end

local function consider(instance: Instance, root: Root)
	if instance:IsA("PointLight") and instance.Name == Data.STATIC_NAME then
		statics[instance] = true
		instance.Enabled = false
		return
	end
	if instance:IsA("Attachment") then
		considerLamp(instance, root)
		return
	end
	if #entries >= Data.MAX_PARTS or not instance:IsA("BasePart") or known[instance] then
		return
	end
	local size = instance.Size
	local role = instance:GetAttribute("Role")
	-- Carte : la pièce s'appelle « Glass » ou « Glow » et regroupe toutes celles de la maison.
	if root.map and (instance.Name == Data.ROLE_GLASS or instance.Name == Data.ROLE_GLOW) then
		role = instance.Name
	end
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
	local found: NightLights.Kind = kind :: NightLights.Kind
	local turn: number? = nil
	if root.map then
		local house, inside = houseOf(instance, root.instance)
		if house == nil or inside then
			return
		end
		turn = NightLights.turn(house.Name)
	else
		local transient, exclusion = inspectAncestors(instance)
		if transient or not NightLights.allowed(found, exclusion) then
			return
		end
		sources[instance] = {
			holder = instance,
			kind = found,
			turn = nil,
			range = Data.LIGHT_RANGE,
			brightness = Data.LIGHT_BRIGHTNESS,
			color = fromRgb(Data.LIGHT_COLOR),
			indoor = false,
			fire = false,
			reach = Data.LIGHT_MAX_DISTANCE,
		}
	end
	local wasNeon = instance.Material == Enum.Material.Neon
	local dayRgb = NightLights.dayColor(found, toRgb(instance.Color), wasNeon)
	local entry: Entry = {
		part = instance,
		kind = found,
		color = instance.Color,
		material = instance.Material,
		transparency = instance.Transparency,
		neon = false,
		dayColor = fromRgb(dayRgb),
		dayMaterial = if wasNeon and found == "glow" then DAY_GLOW_MATERIAL else instance.Material,
		turn = turn,
		applied = -1,
	}
	table.insert(entries, entry)
	known[instance] = entry
	passHour = nil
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
	entry.applied = level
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
-- jour comme à la pleine nuit (niveau constant, donc rien n'est réécrit), les pièces déchargées par le streaming
-- s'accumulent jusqu'à MAX_PARTS et plus aucune lanterne n'est enregistrée.
local PURGE_EVERY_TICKS = 20

local function forget(index: number)
	local part = entries[index].part
	known[part] = nil
	sources[part] = nil
	table.remove(entries, index)
end

-- Oublie les pièces et les lampes qui ne sont plus dans le monde (déchargées ou détruites).
local function purge()
	for index = #entries, 1, -1 do
		if entries[index].part.Parent == nil then
			forget(index)
		end
	end
	for holder in sources do
		if not holder:IsDescendantOf(Workspace) then
			sources[holder] = nil
		end
	end
	for light in statics do
		if not light:IsDescendantOf(Workspace) then
			statics[light] = nil
		end
	end
end

-- Avance le passage en cours d'une tranche : porte les pièces à leur niveau du moment, retire celles qui
-- n'existent plus.
local function applySlice()
	if cursor == 0 then
		return
	end
	local hour = Lighting.ClockTime
	-- La purge a pu raccourcir la liste entre deux images ; une pièce sautée passe au tour suivant.
	local first = math.min(cursor, #entries)
	local last = math.max(1, first - APPLY_CHUNK + 1)
	for index = first, last, -1 do
		local entry = entries[index]
		local level = NightLights.level(hour, entry.turn)
		if entry.part.Parent == nil then
			forget(index)
		elseif
			math.abs(level - entry.applied) >= Data.LEVEL_EPSILON
			or (level ~= entry.applied and (level == 0 or level == 1))
		then
			applyEntry(entry, level)
		end
	end
	cursor = math.max(0, last - 1)
end

-- Demande un passage sur toute la liste. Un passage en cours se termine d'abord : la fin de liste
-- repasse au suivant, le début n'est jamais oublié.
local function startPass()
	local hour = Lighting.ClockTime
	-- En plein jour et en pleine nuit, rien ne peut avoir changé : la liste n'est pas relue.
	if cursor == 0 and (passHour == nil or not NightLights.steady(passHour, hour)) then
		cursor = #entries
		passHour = hour
	end
	appliedLevel = NightLights.level(hour)
end

local function quality(): (string?, boolean)
	local player = Players.LocalPlayer
	local lowEffects = player ~= nil and player:GetAttribute("QualiteEffets") == "basse"
	local id: string? = nil
	if type((QualityController :: any).current) == "function" then
		id = (QualityController :: any).current()
	end
	return id, lowEffects
end

local function ensureSlot(index: number): Slot
	local slot = slots[index]
	if slot ~= nil then
		return slot
	end
	local light = Instance.new("PointLight")
	light.Name = "LumiereDuSoir"
	light.Shadows = false
	light.Brightness = 0
	light.Enabled = false
	local created: Slot = { light = light, source = nil, gain = 0 }
	slots[index] = created
	return created
end

local function releaseSlot(slot: Slot)
	slot.source = nil
	slot.gain = 0
	slot.light.Enabled = false
	slot.light.Parent = nil
end

local function listener(): Vector3?
	local character = Players.LocalPlayer and Players.LocalPlayer.Character
	local root = character and character:FindFirstChild("HumanoidRootPart")
	return if root ~= nil and root:IsA("BasePart") then root.Position else nil
end

local function sourceLevel(source: Source): number
	return if source.indoor then 1 else NightLights.level(Lighting.ClockTime, source.turn)
end

-- Éclat de chaque lampe allumée : heure, distance, montée, vacillement des feux.
local function shine(delta: number)
	local origin = listener()
	if origin == nil then
		return
	end
	local calm = VfxPool.reducedMotion()
	for _, slot in slots do
		local source = slot.source
		if source ~= nil then
			slot.gain = math.min(1, slot.gain + delta / Data.GAIN_SECONDS)
			local value = source.brightness * sourceLevel(source) * slot.gain
			if source.reach == Data.LAMP_MAX_DISTANCE then
				value *= NightLights.distanceGain((positionOf(source) - origin).Magnitude)
			end
			if source.fire then
				value *= NightLights.flicker(clock, source.turn or 0, calm)
			end
			slot.light.Brightness = value
		end
	end
end

-- Choisit les sources qui portent une lumière : les plus proches du joueur, sans dépasser le plafond.
local function refreshLights()
	local id, lowEffects = quality()
	local limit = NightLights.maxLights(id, lowEffects)
	local origin = listener()
	if origin == nil then
		for _, slot in slots do
			releaseSlot(slot)
		end
		return
	end
	local held: { [Source]: Slot } = {}
	for _, slot in slots do
		if slot.source ~= nil then
			held[slot.source] = slot
		end
	end
	local candidates: { NightLights.Candidate } = {}
	local byIndex: { Source } = {}
	for _, source in sources do
		if sourceLevel(source) > 0 and source.holder.Parent ~= nil then
			local position = positionOf(source)
			table.insert(candidates, {
				x = position.X,
				y = position.Y,
				z = position.Z,
				kind = source.kind,
				sticky = held[source] ~= nil,
				reach = source.reach,
			})
			table.insert(byIndex, source)
		end
	end
	local picked = NightLights.pick(
		candidates,
		{ origin.X, origin.Y, origin.Z },
		limit,
		Data.LIGHT_MAX_DISTANCE,
		Data.LIGHT_MIN_SPACING
	)
	local chosen: { [Source]: boolean } = {}
	for _, index in picked do
		chosen[byIndex[index]] = true
	end
	-- Libère les lumières qui ne sont plus retenues (ou au-delà du plafond de qualité).
	for index, slot in slots do
		if slot.source ~= nil and (chosen[slot.source] ~= true or index > limit) then
			held[slot.source] = nil
			releaseSlot(slot)
		end
	end
	-- Pose les nouvelles lumières sur des emplacements libres, et les ombres sur les intérieurs les plus proches.
	local freeIndex = 1
	local shadows = NightLights.maxShadows(id, lowEffects)
	for _, index in picked do
		local source = byIndex[index]
		local slot = held[source]
		if slot == nil then
			while freeIndex <= limit and ensureSlot(freeIndex).source ~= nil do
				freeIndex += 1
			end
			if freeIndex > limit then
				break
			end
			slot = ensureSlot(freeIndex)
			slot.source = source
			slot.light.Color = source.color
			slot.light.Parent = source.holder
			slot.light.Enabled = true
		end
		local shaded = source.indoor and shadows > 0
		if shaded then
			shadows -= 1
		end
		slot.light.Shadows = shaded
		slot.light.Range = if source.indoor and not shaded
			then source.range * Data.NO_SHADOW_RANGE
			else source.range
	end
end

local function step()
	tickCount += 1
	if tickCount % PURGE_EVERY_TICKS == 0 then
		purge()
	end
	startPass()
	if tickCount % Data.LIGHT_REFRESH_TICKS == 0 then
		refreshLights()
	end
end

-- Parcours initial découpé en tranches pour ne jamais figer une image.
local function scan(token: number, root: Root)
	local all = root.instance:GetDescendants()
	local examined = 0
	for _, instance in all do
		if token ~= scanToken then
			return
		end
		consider(instance, root)
		examined += 1
		if examined % Data.SCAN_CHUNK == 0 then
			task.wait()
		end
	end
	-- Les pièces trouvées prennent tout de suite le niveau courant (look de jour compris).
	if token == scanToken then
		-- Le parcours a ajouté des pièces : le passage repart de la fin de la liste.
		cursor = 0
		startPass()
	end
end

-- Suit le décor : pièces déjà là, puis celles qui arrivent (flux de la carte).
local function watch(token: number, root: Root)
	table.insert(
		connections,
		root.instance.DescendantAdded:Connect(function(instance)
			local existing = if instance:IsA("BasePart") then known[instance] else nil
			if existing ~= nil then
				-- Même pièce revenue du streaming : le serveur a remis ses réglages de jour, on réapplique le niveau.
				applyEntry(existing, NightLights.level(Lighting.ClockTime, existing.turn))
				return
			end
			consider(instance, root)
			-- Une pièce qui arrive en pleine nuit s'allume avec les autres.
			local entry = entries[#entries]
			if entry ~= nil and entry.part == instance then
				applyEntry(entry, NightLights.level(Lighting.ClockTime, entry.turn))
			end
		end)
	)
	scan(token, root)
end

function NightLightsController.start()
	if started then
		return
	end
	started = true
	scanToken += 1
	local token = scanToken
	-- Le décor seulement : monstres, coffres et effets vivent ailleurs dans Workspace et gardent leurs lueurs.
	for _, root in Data.ROOTS do
		task.spawn(function()
			local current: Instance? = Workspace
			for _, name in root.path do
				current = if current then current:WaitForChild(name, WORLD_WAIT_SECONDS) else nil
			end
			if current ~= nil and token == scanToken then
				watch(token, { instance = current, map = root.map })
			end
		end)
	end
	table.insert(
		connections,
		RunService.Heartbeat:Connect(function(dt: number)
			clock += dt
			flickerClock += dt
			if flickerClock >= Data.FLICKER_SECONDS then
				shine(flickerClock)
				flickerClock = 0
			end
			accumulator += dt
			if accumulator >= Data.TICK_SECONDS then
				accumulator = 0
				step()
			end
			applySlice()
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
	table.clear(sources)
	for light in statics do
		if light.Parent ~= nil then
			light.Enabled = true
		end
	end
	table.clear(statics)
	for _, slot in slots do
		slot.light:Destroy()
	end
	table.clear(slots)
	appliedLevel = 0
	accumulator = 0
	tickCount = 0
	cursor = 0
	passHour = nil
end

-- Pour les tests et le diagnostic : niveau écrit sur les pièces et nombre de lumières allumées.
function NightLightsController.state(): (number, number, number)
	local lit = 0
	for _, slot in slots do
		if slot.source ~= nil then
			lit += 1
		end
	end
	return appliedLevel, #entries, lit
end

return NightLightsController
