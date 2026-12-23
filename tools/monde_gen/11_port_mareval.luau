--!strict
-- Lot 11 : Port de Mareval composé autour des quais (cycle 2, lot C).
-- Le ponton existant (x = -640, du rivage à shore + 75, pont à y = 3) reçoit une place d'accueil pavée avec une ancre monumentale
-- (point focal), des lampadaires, des bancs, des piles de tonneaux et de caisses ; des barques sont amarrées de chaque côté,
-- une cabane de pêcheur sur pilotis, un ponton annexe, une épave échouée, une bouée-cloche à l'entrée de la rade et des rochers
-- sur la plage. Graine fixe 110101. Dossier World.DecorPort remplacé à chaque lancement.
-- Prérequis : 00_lib_decor.luau installé (avec l'option fixedY).
local ServerStorage = game:GetService("ServerStorage")
local Lib = require(ServerStorage:WaitForChild("_CarteLib")) :: any

local FOLDER = "DecorPort"
local SEED = 110101
local PIER_X = -640 -- axe du ponton existant (02_villes.lua)
local DECK_Y = 3.0 -- dessus du pont : planches centrées à 2,6, épaisseur 0,8
local WATER_Y = 0 -- niveau de la mer mesuré
local PIER_HALF = 7 -- demi-largeur du pont (studs)
local SHORE_Z0 = 640 -- départ de la recherche du rivage, comme 02_villes.lua
local SHORE_LIMIT = 960
local SHORE_GROUND = 0.5 -- sol sous lequel on est à l'eau
local SHORE_STEP = 4
local PLAZA_BACK = 32 -- recul de la place pavée par rapport au rivage (studs)
local PLAZA_R = 13 -- rayon de la place (studs)
local PLAZA_THICK = 1.2
local PAVE_COLOR = Color3.fromRGB(128, 118, 104)
local LAMP_COLOR = Color3.fromRGB(255, 180, 100)
local LAMP_RANGE = 18 -- studs, comme les lanternes d'Anse
local LAMP_BRIGHTNESS = 0.8
local SCALE_PROP = 0.62
local ANCHOR_SHIFT_X = -6 -- l'ancre quitte le centre de la place : la ronde du colporteur de NpcMarcheData passe par x = -636
local ANCHOR_SHIFT_Z = -2 -- échelle du mobilier, identique à Anse

Lib.addTris({
	ancre_12 = 2857,
	cabane_pecheur_pilotis = 10596,
	ponton_embarcadere_24 = 13096,
	barque_pecheur_12 = 5510,
	canoe_8 = 3946,
	epave_barque_14 = 5408,
	bouee_cloche_15 = 2052,
	bouees_flotteurs = 5602,
	tonneaux_port = 7132,
	caisses_port = 3129,
	pilotis_groupe = 3972,
	epave_sloop_30 = 7516,
})

local reserved: { { number | string } } = {
	{ -606, 636, 8, "PNJ boutique" },
	{ -647, 630, 8, "PNJ marchand" },
	{ -640, 855, 4, "PNJ pêcheur ponton" }, -- NpcHabitantsLocaux.lua
	{ -636.5, 852, 4, "PNJ pêcheuse ponton" },
	{ -622, 848, 4, "PNJ docker" },
	{ -619, 848, 4, "PNJ docker" },
}
local ctx = Lib.begin(FOLDER, SEED, reserved)
local rng = ctx.rng :: Random
local log: { string } = {}

local shore = SHORE_Z0
while shore < SHORE_LIMIT and (Lib.ground(PIER_X, shore) or 0) > SHORE_GROUND do
	shore += SHORE_STEP
end
table.insert(
	log,
	string.format(
		"rivage mesuré à z = %d, pont du ponton y = %.1f, mer y = %.1f",
		shore,
		DECK_Y,
		WATER_Y
	)
)

local function lamp(x: number, z: number)
	local m = Lib.place(ctx, "lampadaire_fer", x, z, rng:NextNumber(0, math.pi * 2), {
		scale = SCALE_PROP,
		free = true,
		overlap = false,
		roadClear = 0,
		maxSlope = 3,
		buryMax = 0.3,
		lot = "port",
	})
	if m then
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") and p:GetAttribute("Role") == "Glow" then
				local l = Instance.new("PointLight")
				l.Color, l.Range, l.Brightness, l.Shadows =
					LAMP_COLOR, LAMP_RANGE, LAMP_BRIGHTNESS, false
				l.Parent = p
				break
			end
		end
		m.Name = "LanterneCarte"
	end
end
local function ground(
	name: string,
	x: number,
	z: number,
	look: number | Vector3,
	scale: number,
	slope: number?
)
	return Lib.placeFirst(
		ctx,
		name,
		{ { x, z }, { x + 2, z }, { x - 2, z }, { x, z + 2.5 }, { x, z - 2.5 } },
		look,
		{
			scale = scale,
			roadClear = 0,
			free = true,
			maxSlope = slope or 2,
			buryMax = 0.4,
			sink = 0.2,
			lot = "port",
		},
		false
	)
end
local function onDeck(name: string, x: number, z: number, yaw: number, scale: number)
	return Lib.place(
		ctx,
		name,
		x,
		z,
		yaw,
		{ scale = scale, roadClear = 0, free = true, fixedY = DECK_Y - 0.05, lot = "port" }
	)
end
local function onWater(
	name: string,
	x: number,
	z: number,
	yaw: number,
	scale: number,
	draft: number
)
	return Lib.place(
		ctx,
		name,
		x,
		z,
		yaw,
		{ scale = scale, roadClear = 0, free = true, fixedY = WATER_Y - draft, lot = "port" }
	)
end

-- 1. Place pavée au pied du ponton, avec l'ancre en point focal ------------------------------------------------
local px, pz = PIER_X, shore - PLAZA_BACK
local gMin, gMax = math.huge, -math.huge
for a = 0, 7 do
	local gx, gz =
		px + math.cos(a * math.pi / 4) * PLAZA_R, pz + math.sin(a * math.pi / 4) * PLAZA_R
	local g = Lib.ground(gx, gz)
	if g then
		gMin, gMax = math.min(gMin, g), math.max(gMax, g)
	end
end
local gc = Lib.ground(px, pz) or gMax
local plazaTop = math.max(gMax, gc) + 0.15
local plaza = Instance.new("Part")
plaza.Name = "PlacePort"
plaza.Anchored, plaza.CanTouch, plaza.CastShadow = true, false, false
plaza.Shape = Enum.PartType.Cylinder
plaza.Size = Vector3.new(plazaTop - gMin + PLAZA_THICK, PLAZA_R * 2, PLAZA_R * 2)
plaza.CFrame = CFrame.new(px, (plazaTop + gMin - PLAZA_THICK) / 2, pz)
	* CFrame.Angles(0, 0, math.pi / 2)
plaza.Material, plaza.Color = Enum.Material.Cobblestone, PAVE_COLOR
plaza.Parent = ctx.folder
table.insert(
	log,
	string.format(
		"place pavée r%d à (%d, %d), dessus y = %.2f, écart de sol %.2f",
		PLAZA_R,
		px,
		pz,
		plazaTop,
		gMax - gMin
	)
)

local anchor = Lib.place(ctx, "ancre_12", px + ANCHOR_SHIFT_X, pz + ANCHOR_SHIFT_Z, math.rad(35), {
	scale = 0.5,
	roadClear = 0,
	free = true,
	fixedY = plazaTop - 0.05,
	lot = "port",
	ignore = { plaza },
})
if not anchor then
	table.insert(ctx.failures, "ancre_12 : " .. ctx.lastWhy)
end
for k = 0, 3 do -- lampadaires aux quatre coins de la place
	local a = math.rad(45 + k * 90)
	lamp(px + math.cos(a) * (PLAZA_R - 2.2), pz + math.sin(a) * (PLAZA_R - 2.2))
end
for _, off in { -1, 1 } do -- bancs tournés vers l'ancre
	local bx, bz = px + off * (PLAZA_R - 5), pz + 3
	Lib.place(ctx, "banc_bois", bx, bz, Vector3.new(px, plazaTop, pz), {
		scale = 0.8,
		roadClear = 0,
		free = true,
		fixedY = plazaTop - 0.05,
		lot = "port",
		ignore = { plaza },
	})
end
-- piles de tonneaux et de caisses au pied de la place, côté ville
Lib.place(
	ctx,
	"tonneaux_port",
	px - 17,
	pz - 9,
	math.rad(15),
	{ scale = 0.6, roadClear = 0, free = true, maxSlope = 2, lot = "port" }
)
Lib.place(
	ctx,
	"caisses_port",
	px + 16,
	pz - 8,
	math.rad(-20),
	{ scale = 0.7, roadClear = 0, free = true, maxSlope = 2, lot = "port" }
)

-- 2. Lampadaires le long du chemin de la place vers la ville (axe du ponton) -----------------------------------
for z = 690, shore - PLAZA_BACK - PLAZA_R - 10, 28 do
	lamp(PIER_X + (if (z // 28) % 2 == 0 then 9 else -9), z)
end

-- 3. Sur le ponton : piles de tonneaux et de caisses sur les bords, passage central dégagé -------------------------
onDeck("tonneaux_port", PIER_X - PIER_HALF + 3.5, shore + 8, math.rad(90), 0.45)
onDeck("caisses_port", PIER_X + PIER_HALF - 3, shore + 26, math.rad(-10), 0.5)
onDeck("tonneaux_port", PIER_X - PIER_HALF + 3.5, shore + 44, math.rad(80), 0.45)
onDeck("caisses_port", PIER_X + PIER_HALF - 3, shore + 36, math.rad(15), 0.5) -- loin des PNJ du ponton (z 848 à 855)

-- 4. Barques et canoë amarrés de chaque côté ---------------------------------------------------------------------
onWater("barque_pecheur_12", PIER_X - PIER_HALF - 6.5, shore + 22, math.rad(92), 0.75, 0.9)
onWater("barque_pecheur_12", PIER_X + PIER_HALF + 6.5, shore + 46, math.rad(-88), 0.75, 0.9)
onWater("canoe_8", PIER_X - PIER_HALF - 5, shore + 56, math.rad(85), 0.8, 0.6)
onWater("barque_pecheur_12", PIER_X + 28, shore + 88, math.rad(-20), 0.75, 0.9)
onWater("bouees_flotteurs", PIER_X - 26, shore + 34, math.rad(30), 0.5, 0.4)
onWater("bouee_cloche_15", PIER_X + 12, shore + 118, 0, 0.7, 3.2)

-- 5. Cabane de pêcheur sur pilotis, épave échouée, ponton annexe, rochers de plage -------------------------------------
ground("cabane_pecheur_pilotis", PIER_X - 40, shore - 8, Vector3.new(PIER_X, 0, shore + 40), 0.8, 5)
ground("epave_barque_14", PIER_X - 60, shore - 34, Vector3.new(PIER_X - 20, 0, shore - 10), 0.9, 4)
Lib.placeFirst(
	ctx,
	"ponton_embarcadere_24",
	{ { PIER_X + 52, shore + 4 }, { PIER_X + 60, shore + 2 }, { PIER_X + 46, shore + 8 } },
	Vector3.new(PIER_X + 52, 0, shore + 90),
	{
		scale = 0.7,
		roadClear = 0,
		free = true,
		maxSlope = 8,
		buryMax = 0.7,
		sink = 1.2,
		lot = "port",
	},
	true
)
for _, r in { { -708, -62 }, { -684, -48 }, { -588, -40 }, { -566, -26 }, { -604, -52 } } do
	local nm = ({
		"rocher_gros_a",
		"rocher_gros_b",
		"rocher_moyen_a",
		"rocher_moyen_b",
		"eboulis_gres",
	})[rng:NextInteger(1, 5)]
	Lib.placeFirst(
		ctx,
		nm,
		{ { r[1], shore + r[2] }, { r[1] + 4, shore + r[2] + 3 }, { r[1] - 4, shore + r[2] - 3 } },
		rng:NextNumber(0, math.pi * 2),
		{
			scale = rng:NextNumber(0.9, 1.5),
			roadClear = 0,
			free = true,
			maxSlope = 4,
			buryMax = 0.45,
			sink = 0.5,
			lot = "port",
		},
		true
	)
end

return Lib.report(ctx, "DecorPort") .. "\n" .. table.concat(log, "\n")
