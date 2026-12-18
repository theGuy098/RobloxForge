--!strict
-- Bruits de pas (logique pure, sans aucune API Roblox, déterministe).
--
-- Le matériau du sol donne une famille sonore ; la vitesse règle la cadence ; une graine stable (joueur
-- et numéro de pas) donne de petites variations de volume et de hauteur, identiques d'un client à
-- l'autre. Les identifiants `step_<famille>_<1..4>` sont logiques : aucun identifiant Roblox n'est
-- encore fourni (voir docs/direction_audio.md). Les pas du personnage restent ceux de Roblox tant que
-- ces sons ne sont pas branchés.

local Seeded = (require :: any)(
	if game ~= nil
		then game:GetService("ReplicatedStorage")
			:WaitForChild("Shared")
			:WaitForChild("logic")
			:WaitForChild("Seeded")
		else "./Seeded"
)

local Footsteps = {}

Footsteps.FAMILIES =
	{ "herbe", "terre", "pierre", "bois", "metal", "neige", "sable", "eau", "tapis" }

-- Famille de repli : la terre battue est le sol le plus neutre quand le matériau est inconnu.
local DEFAULT_FAMILY = "terre"

-- Noms de Enum.Material (chaînes) vers leur famille. Les matériaux absents prennent DEFAULT_FAMILY.
local FAMILY_OF: { [string]: string } = {
	Grass = "herbe",
	LeafyGrass = "herbe",
	Ground = "terre",
	Mud = "terre",
	Pavement = "pierre",
	Concrete = "pierre",
	Cobblestone = "pierre",
	Slate = "pierre",
	Rock = "pierre",
	Basalt = "pierre",
	Brick = "pierre",
	Asphalt = "pierre",
	Limestone = "pierre",
	Granite = "pierre",
	Marble = "pierre",
	Pebble = "pierre",
	Sandstone = "sable",
	Sand = "sable",
	Wood = "bois",
	WoodPlanks = "bois",
	Metal = "metal",
	CorrodedMetal = "metal",
	DiamondPlate = "metal",
	Foil = "metal",
	Snow = "neige",
	Glacier = "neige",
	Ice = "neige",
	Water = "eau",
	Fabric = "tapis",
}

-- Vitesse en dessous de laquelle le personnage est considéré à l'arrêt (studs par seconde).
local MIN_SPEED = 1
-- Longueur d'un pas, en studs. Estimations à régler au test sur téléphone.
local STRIDE_WALK = 2.4
local STRIDE_RUN = 3.2
-- Bornes de la cadence : un pas plus court que 0,22 s sonne comme un bourdonnement.
local MIN_INTERVAL = 0.22
local MAX_INTERVAL = 0.9

-- Audition : plein volume jusqu'à NEAR_STUDS, décroissance linéaire jusqu'à MAX_DISTANCE.
local NEAR_STUDS = 10
local MAX_DISTANCE = 45

-- Amplitude des variations : ±12 % de volume et ±6 % de hauteur, pour éviter la répétition mécanique.
local VOLUME_SPREAD = 0.12
local PITCH_SPREAD = 0.06

-- Nombre de sons de pas simultanés par client : plus bas sur mobile, où la mémoire audio est serrée.
local MAX_CONCURRENT = { pc = 8, mobile = 4 }

local function finite(value: any): boolean
	return type(value) == "number" and value == value and value ~= math.huge and value ~= -math.huge
end

-- Famille sonore d'un matériau (nom de Enum.Material, ou nil). Inconnu : famille de repli.
function Footsteps.family(materialName: any): string
	if type(materialName) ~= "string" then
		return DEFAULT_FAMILY
	end
	return FAMILY_OF[materialName] or DEFAULT_FAMILY
end

-- Durée entre deux pas, en secondes ; nil à l'arrêt ou pour une vitesse invalide.
function Footsteps.interval(speed: any, running: boolean): number?
	if not finite(speed) or speed < MIN_SPEED then
		return nil
	end
	local stride = if running then STRIDE_RUN else STRIDE_WALK
	return math.clamp(stride / speed, MIN_INTERVAL, MAX_INTERVAL)
end

-- Identifiant logique du son d'un pas. Les quatre variantes tournent d'un pas à l'autre.
function Footsteps.soundId(family: string, step: number): string
	local known = if table.find(Footsteps.FAMILIES, family) then family else DEFAULT_FAMILY
	local index = if finite(step) then math.floor(step) % 4 + 1 else 1
	return `step_{known}_{index}`
end

-- Variation de volume et de hauteur d'un pas, déterministe pour un joueur et un numéro de pas donnés.
-- Renvoie des facteurs multiplicatifs : volume autour de 1, hauteur autour de 1.
function Footsteps.variation(seed: string, step: number): { volume: number, pitch: number }
	-- Un numéro de pas invalide compte comme le pas 0 : la variation reste stable au lieu de planter.
	local index = if finite(step) then math.floor(step) else 0
	local rng = Seeded.new(`pas:{seed}:{index}`)
	local volumeRoll = rng() * 2 - 1
	local pitchRoll = rng() * 2 - 1
	return {
		volume = 1 + VOLUME_SPREAD * volumeRoll,
		pitch = 1 + PITCH_SPREAD * pitchRoll,
	}
end

-- Vrai si le pas est assez proche pour être entendu.
function Footsteps.audible(distance: any): boolean
	return finite(distance) and distance >= 0 and distance < MAX_DISTANCE
end

-- Volume d'un pas selon la distance : 1 jusqu'à NEAR_STUDS, 0 à MAX_DISTANCE et au-delà.
function Footsteps.volume(distance: any): number
	if not finite(distance) or distance < 0 then
		return 0
	end
	if distance <= NEAR_STUDS then
		return 1
	end
	return math.max(0, 1 - (distance - NEAR_STUDS) / (MAX_DISTANCE - NEAR_STUDS))
end

-- Plafond de sons de pas simultanés selon la plateforme.
function Footsteps.maxConcurrent(mobile: boolean): number
	return if mobile then MAX_CONCURRENT.mobile else MAX_CONCURRENT.pc
end

-- Vrai si un pas de plus peut démarrer, `active` étant le nombre de pas en cours de lecture.
function Footsteps.canStart(active: number, mobile: boolean): boolean
	return finite(active) and active < Footsteps.maxConcurrent(mobile)
end

return Footsteps
