--!strict
-- Particules d'ambiance du monde : fumée, braises, poussière, feuilles, lucioles, embruns, brume.
-- Données pures (aucune API Roblox) : la logique de choix vit dans logic/AmbientParticles.lua et le
-- contrôleur (controllers/AmbientParticlesController.lua) ne fait que poser les émetteurs.
--
-- Principe : un petit groupe d'émetteurs (`tiers[...].slots`) suit le joueur. À chaque rafraîchissement,
-- les sources candidates (objets étiquetés, ancres des villes, sol sous le joueur) sont pondérées par
-- l'heure, le sol et la distance ; les meilleures reçoivent un émetteur, dans la part du plafond de
-- particules laissée à l'ambiance (`AMBIENT_SHARE`), le reste étant réservé au combat.

export type Rgb = { number }
-- { temps (0 à 1), valeur } et { temps (0 à 1), r, g, b }.
export type Curve = { { number } }
export type ColorCurve = { { number } }

export type Emitter = {
	name: string,
	-- Textures du moteur (rbxasset://textures/particles/...) : aucune image à téléverser.
	texture: string,
	-- Particules par seconde à pleine intensité ; durée de vie { min, max } en secondes.
	rate: number,
	lifetime: { number },
	speed: { number },
	-- Dispersion en degrés.
	spread: number,
	size: Curve,
	transparency: Curve,
	color: ColorCurve,
	-- Accélération en studs/s² (vent, flottaison, gravité).
	acceleration: { number },
	lightEmission: number,
	-- Rotation en degrés/s { min, max }.
	rotSpeed: { number },
	-- Décalage par rapport au point d'ancrage, en studs.
	offset: { number },
}

export type Window = {
	-- Heures de jeu (0 à 24) ; si `to` < `from`, la fenêtre passe minuit.
	from: number,
	to: number,
	-- Durée (heures) du fondu d'entrée et de sortie, à l'intérieur de la fenêtre.
	fade: number,
}

export type Kind = {
	id: string,
	-- Faux : déjà fourni par un autre contrôleur (MapAnimController). Voir le rapport pour le basculer.
	enabled: boolean,
	-- "tag" : objets étiquetés (CollectionService) ; "place" : seulement les ancres des villes (`places`) ;
	-- "feet" : sous les pieds du joueur ; "ring" : points répartis autour du joueur.
	anchor: string,
	tag: string?,
	-- Matériaux de Terrain (noms de Enum.Material) sous le joueur où cette source existe ; nil = partout.
	grounds: { string }?,
	-- Heures où la source existe ; nil = tout le jour.
	hours: Window?,
	-- Émetteurs en même temps pour cette source, et priorité (petit = d'abord) à égalité de poids.
	maxSlots: number,
	priority: number,
	-- Intensité sous mouvement réduit : 0 = coupée, 1 = inchangée.
	calmScale: number,
	-- Le point d'ancrage est le haut de la pièce étiquetée (cheminée).
	offsetTop: boolean,
	-- Intensité selon la vitesse du joueur (poussière) : { vitesse nulle, vitesse de marche }.
	speedWeight: { number }?,
	-- Distance (studs) autour du joueur où se placent les points d'un anneau.
	ringRadius: { number }?,
	emitters: { Emitter },
}

export type Anchor = { kind: string, x: number, y: number, z: number }
export type Place = { anchors: { Anchor } }
export type Tier = {
	-- Émetteurs réutilisés autour du joueur.
	slots: number,
	-- Multiplicateur du débit de toutes les sources.
	rateScale: number,
}

local AmbientParticlesData = {}

-- Rien au-delà de cette distance au joueur (studs).
AmbientParticlesData.RANGE = 80
-- Part du plafond de particules de VfxPool laissée à l'ambiance : le reste (70 %) est au combat.
AmbientParticlesData.AMBIENT_SHARE = 0.3
-- Période de choix des sources (secondes) : jamais d'analyse à chaque image.
AmbientParticlesData.REFRESH = 0.5
-- Une source ne reçoit un émetteur que si au moins cette part de son débit est accordée.
AmbientParticlesData.MIN_GRANT = 0.35
-- Deux sources du même type plus proches que cela (studs) n'en font qu'une.
AmbientParticlesData.DUPLICATE_RADIUS = 4
-- Bonus de score d'une source déjà active (évite qu'un émetteur saute d'une source à l'autre).
AmbientParticlesData.STICKY_BONUS = 0.15
-- Au-delà de cette vitesse (studs/s) la poussière est à son maximum (marche normale : 16).
AmbientParticlesData.WALK_SPEED = 16
-- Hauteur du point sous le joueur où part le rayon vers le sol, et sa portée (studs).
AmbientParticlesData.GROUND_RAY_UP = 4
AmbientParticlesData.GROUND_RAY_DOWN = 24

AmbientParticlesData.tiers = {
	tres_bas = { slots = 3, rateScale = 0.5 },
	bas = { slots = 4, rateScale = 0.7 },
	moyen = { slots = 6, rateScale = 1 },
	haut = { slots = 8, rateScale = 1 },
} :: { [string]: Tier }
AmbientParticlesData.DEFAULT_TIER = "bas"

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local SPARK = "rbxasset://textures/particles/sparkles_main.dds"
local SQUARE = "rbxasset://textures/particles/SquareParticle.png"
-- Orbe rond et doux dessiné pour le jeu (art/export/premium/lumiere/orbe_doux_64.png, envoyé) : lueurs du soir.
local ORB = "rbxassetid://107564268095728"
AmbientParticlesData.ORB_TEXTURE = ORB
AmbientParticlesData.textures = { SMOKE, SPARK, SQUARE }

-- Sols où poussent l'herbe et le sous-bois.
local GREEN = { "Grass", "LeafyGrass", "Mud" }
-- Sols secs : chemins de terre, sable, pavés.
local DRY = { "Ground", "Sand", "Pavement", "Cobblestone", "Limestone", "Sandstone", "Asphalt" }

AmbientParticlesData.kinds = {
	-- Fumée des cheminées (étiquette OrreChimney posée par CityDecor et HighVillageService, ancres de
	-- `places` pour les cheminées du décor de la carte). Reprise de MapAnimController, qui ne l'émet plus.
	{
		id = "chimney",
		enabled = true,
		anchor = "tag",
		tag = "OrreChimney",
		maxSlots = 4,
		priority = 3,
		calmScale = 0.5,
		offsetTop = true,
		emitters = {
			{
				name = "fumee",
				texture = SMOKE,
				rate = 3,
				lifetime = { 4, 6 },
				speed = { 2, 4 },
				spread = 10,
				size = { { 0, 1.4 }, { 1, 6 } },
				transparency = { { 0, 0.55 }, { 0.7, 0.85 }, { 1, 1 } },
				color = { { 0, 190, 188, 184 }, { 1, 150, 150, 152 } },
				acceleration = { 1.2, 0.6, 0.4 },
				lightEmission = 0,
				rotSpeed = { -20, 20 },
				offset = { 0, 0, 0 },
			},
		},
	},
	-- Braises et étincelles au-dessus d'une enclume (étiquette « Forge » de ForgeService).
	{
		id = "forge",
		enabled = true,
		anchor = "tag",
		tag = "Forge",
		maxSlots = 2,
		priority = 1,
		calmScale = 0.3,
		offsetTop = true,
		emitters = {
			{
				name = "braises",
				texture = SPARK,
				rate = 6,
				lifetime = { 1.6, 2.6 },
				speed = { 1.5, 3.5 },
				spread = 35,
				size = { { 0, 0.35 }, { 0.5, 0.25 }, { 1, 0.05 } },
				transparency = { { 0, 0.1 }, { 0.7, 0.3 }, { 1, 1 } },
				color = { { 0, 255, 190, 90 }, { 0.5, 255, 120, 40 }, { 1, 150, 40, 20 } },
				acceleration = { 0.6, 2.2, 0.3 },
				lightEmission = 1,
				rotSpeed = { -90, 90 },
				offset = { 0, 0.6, 0 },
			},
			{
				name = "etincelles",
				texture = SPARK,
				rate = 3,
				lifetime = { 0.4, 0.8 },
				speed = { 6, 10 },
				spread = 50,
				size = { { 0, 0.3 }, { 1, 0.05 } },
				transparency = { { 0, 0 }, { 1, 1 } },
				color = { { 0, 255, 235, 170 }, { 1, 255, 150, 60 } },
				acceleration = { 0, -22, 0 },
				lightEmission = 1,
				rotSpeed = { 0, 0 },
				offset = { 0, 0.8, 0 },
			},
		},
	},
	-- Poussière des chemins : un voile bas sous les pieds, plus dense quand on court.
	{
		id = "dust",
		enabled = true,
		anchor = "feet",
		grounds = DRY,
		maxSlots = 1,
		priority = 2,
		calmScale = 0,
		offsetTop = false,
		speedWeight = { 0.2, 1 },
		emitters = {
			{
				name = "poussiere",
				texture = SMOKE,
				rate = 8,
				lifetime = { 1.2, 2.2 },
				speed = { 0.8, 2 },
				spread = 40,
				size = { { 0, 0.8 }, { 1, 3.2 } },
				transparency = { { 0, 0.82 }, { 0.4, 0.88 }, { 1, 1 } },
				color = { { 0, 196, 176, 140 }, { 1, 170, 152, 120 } },
				acceleration = { 1.5, 0.35, 0.5 },
				lightEmission = 0,
				rotSpeed = { -25, 25 },
				offset = { 0, 0.3, 0 },
			},
		},
	},
	-- Pollen : grains clairs qui flottent au-dessus de l'herbe et des arbres, de jour. Les feuilles qui
	-- tombent sont déjà faites par MapAnimController (pièces) : pas de doublon ici.
	{
		id = "pollen",
		enabled = true,
		anchor = "ring",
		grounds = GREEN,
		hours = { from = 6, to = 19, fade = 1 },
		maxSlots = 2,
		priority = 4,
		calmScale = 0,
		offsetTop = false,
		ringRadius = { 10, 32 },
		emitters = {
			{
				name = "pollen",
				texture = SPARK,
				rate = 2.2,
				lifetime = { 6, 9 },
				speed = { 0.2, 0.6 },
				spread = 180,
				size = { { 0, 0.3 }, { 0.5, 0.45 }, { 1, 0.2 } },
				transparency = { { 0, 1 }, { 0.2, 0.35 }, { 0.8, 0.45 }, { 1, 1 } },
				color = { { 0, 255, 238, 150 }, { 1, 255, 224, 120 } },
				acceleration = { 0.6, 0.15, 0.3 },
				lightEmission = 0.5,
				rotSpeed = { 0, 0 },
				offset = { 0, 3, 0 },
			},
		},
	},
	-- Eau de la fontaine (étiquette OrreFountain de CityService, ancre de `places` pour celle d'Anse).
	-- Reprise de MapAnimController : jet un peu moins dense (40/s au lieu de 60/s) pour tenir dans le plafond.
	{
		id = "fountain",
		enabled = true,
		anchor = "tag",
		tag = "OrreFountain",
		maxSlots = 1,
		priority = 2,
		calmScale = 0.4,
		offsetTop = true,
		emitters = {
			{
				name = "jet",
				texture = SPARK,
				rate = 40,
				lifetime = { 1.1, 1.4 },
				speed = { 14, 18 },
				spread = 28,
				size = { { 0, 0.7 }, { 1, 0.3 } },
				transparency = { { 0, 0.2 }, { 1, 0.7 } },
				color = { { 0, 190, 226, 255 }, { 1, 190, 226, 255 } },
				acceleration = { 0, -30, 0 },
				lightEmission = 0.5,
				rotSpeed = { 0, 0 },
				offset = { 0, 0.2, 0 },
			},
		},
	},
	-- Éclaboussures au pied de la cruche de la statue (fontaine d'Anse, sans objet étiqueté).
	{
		id = "splash",
		enabled = true,
		anchor = "place",
		maxSlots = 1,
		priority = 2,
		calmScale = 0.4,
		offsetTop = false,
		emitters = {
			{
				name = "eclaboussures",
				texture = SPARK,
				rate = 14,
				lifetime = { 0.5, 0.8 },
				speed = { 2, 4 },
				spread = 35,
				size = { { 0, 0.25 }, { 1, 0.5 } },
				transparency = { { 0, 0.2 }, { 1, 1 } },
				color = { { 0, 235, 246, 255 }, { 1, 190, 220, 240 } },
				acceleration = { 0, -14, 0 },
				lightEmission = 0.3,
				rotSpeed = { 0, 0 },
				offset = { 0, 0.1, 0 },
			},
		},
	},
	-- Lucioles : points verts doux, la nuit, au-dessus de l'herbe. MapAnimController en fait déjà (22
	-- pièces Neon, pas des particules) : désactivées ici pour ne pas les doubler.
	{
		id = "fireflies",
		enabled = false,
		anchor = "ring",
		grounds = GREEN,
		hours = { from = 20, to = 5, fade = 0.5 },
		maxSlots = 3,
		priority = 5,
		calmScale = 0.3,
		offsetTop = false,
		ringRadius = { 5, 28 },
		emitters = {
			{
				name = "lucioles",
				texture = SPARK,
				rate = 1.6,
				lifetime = { 4, 6 },
				speed = { 0.2, 0.7 },
				spread = 180,
				size = { { 0, 0.15 }, { 0.3, 0.5 }, { 0.7, 0.4 }, { 1, 0.1 } },
				transparency = { { 0, 1 }, { 0.2, 0.1 }, { 0.8, 0.3 }, { 1, 1 } },
				color = { { 0, 214, 255, 120 }, { 1, 160, 240, 90 } },
				acceleration = { 0.15, 0.1, 0.1 },
				lightEmission = 1,
				rotSpeed = { 0, 0 },
				offset = { 0, 1.8, 0 },
			},
		},
	},
	-- Lueurs du soir : petits points dorés suspendus dans la couronne de certains grands arbres, du
	-- couchant au début de la nuit. Rares (2 sources, une trentaine de particules vivantes au plus).
	-- Les arbres sont étiquetés par LightShaftsController (une part d'entre eux, tirée de leur position),
	-- sans toucher aux modèles. Le pollen de jour et les lucioles de MapAnimController restent à part.
	{
		id = "eveil",
		enabled = true,
		anchor = "tag",
		tag = "OrreLueurs",
		hours = { from = 17.5, to = 21.5, fade = 1.5 },
		maxSlots = 2,
		priority = 5,
		calmScale = 0.3,
		offsetTop = true,
		emitters = {
			{
				name = "lueurs",
				texture = ORB,
				rate = 2.4,
				lifetime = { 6, 10 },
				speed = { 0.8, 2.2 },
				spread = 180,
				size = { { 0, 0.3 }, { 0.35, 1.1 }, { 0.75, 0.8 }, { 1, 0.2 } },
				transparency = { { 0, 1 }, { 0.25, 0.2 }, { 0.75, 0.4 }, { 1, 1 } },
				color = { { 0, 255, 200, 100 }, { 1, 255, 168, 72 } },
				acceleration = { 0.08, 0.1, 0.06 },
				lightEmission = 1,
				rotSpeed = { 0, 0 },
				offset = { 0, -9, 0 },
			},
		},
	},
	-- Embruns au port : gouttelettes qui jaillissent d'une ancre de quai (`places`).
	{
		id = "spray",
		enabled = true,
		anchor = "place",
		maxSlots = 2,
		priority = 3,
		calmScale = 0,
		offsetTop = false,
		emitters = {
			{
				name = "embruns",
				texture = SPARK,
				rate = 8,
				lifetime = { 0.7, 1.1 },
				speed = { 5, 9 },
				spread = 30,
				size = { { 0, 0.4 }, { 1, 0.9 } },
				transparency = { { 0, 0.25 }, { 0.6, 0.5 }, { 1, 1 } },
				color = { { 0, 235, 246, 255 }, { 1, 200, 226, 240 } },
				acceleration = { 1.5, -18, 0.5 },
				lightEmission = 0.3,
				rotSpeed = { 0, 0 },
				offset = { 0, 0.3, 0 },
			},
		},
	},
	-- Brume basse à l'aube : nappes très lentes et très claires qui flottent au ras du sol.
	{
		id = "mist",
		enabled = true,
		anchor = "ring",
		grounds = { "Grass", "LeafyGrass", "Mud", "Ground", "Sand", "Water" },
		-- Pleine dès avant 5 h 18, l'heure la plus brumeuse de l'aube (atmosphereHaze de LightingData).
		hours = { from = 4.25, to = 8, fade = 1 },
		maxSlots = 3,
		priority = 6,
		calmScale = 0.5,
		offsetTop = false,
		ringRadius = { 18, 55 },
		emitters = {
			{
				name = "brume",
				texture = SMOKE,
				rate = 1.1,
				lifetime = { 7, 10 },
				speed = { 0.4, 1 },
				spread = 180,
				size = { { 0, 14 }, { 1, 24 } },
				transparency = { { 0, 1 }, { 0.25, 0.9 }, { 0.75, 0.92 }, { 1, 1 } },
				color = { { 0, 214, 224, 234 }, { 1, 226, 232, 240 } },
				acceleration = { 0.4, 0.05, 0.2 },
				lightEmission = 0,
				rotSpeed = { -4, 4 },
				offset = { 0, 1.2, 0 },
			},
		},
	},
} :: { Kind }

-- Ancres des villes (studs, relevées dans Studio) pour les sources sans objet étiqueté. Clé = identifiant
-- de WorldPlaces ; `kind` = identifiant d'un type ci-dessus. Un objet étiqueté au même endroit ne compte
-- qu'une fois (DUPLICATE_RADIUS).
AmbientParticlesData.places = {
	anse_aux_mouettes = {
		anchors = {
			-- Enclume de la forge (façade (-22, 272)) et brasero de la place.
			{ kind = "forge", x = -22, y = 14.5, z = 268 },
			{ kind = "forge", x = -6, y = 18.5, z = 298 },
			-- Fontaine de la place : l'eau tombe de la cruche dans le bassin (impact relevé au rayon).
			{ kind = "splash", x = -0.9, y = 17.4, z = 284.3 },
			-- Cheminées des maisons de la place (sommets relevés au rayon depuis des captures) : brisants_maison,
			-- maison blanche, couronne_chalet, maison de brique, sylvestres_boutique.
			{ kind = "chimney", x = 1.9, y = 35.8, z = 308.6 },
			{ kind = "chimney", x = 24.3, y = 29, z = 306.1 },
			{ kind = "chimney", x = 43.3, y = 27.8, z = 306.7 },
			{ kind = "chimney", x = -15.9, y = 30, z = 314.4 },
			{ kind = "chimney", x = -18.7, y = 39.5, z = 298.1 },
		},
	},
	-- Quai : deux points de rive mesurés (eau à y = 0).
	port_de_mareval = {
		anchors = {
			{ kind = "spray", x = -690, y = 0.3, z = 772 },
			{ kind = "spray", x = -660, y = 0.3, z = 782 },
		},
	},
} :: { [string]: Place }

return AmbientParticlesData
