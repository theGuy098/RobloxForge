--!strict
-- Gestes d'ouverture des interfaces (plan directeur, §20.4). Chaque geste a une anticipation (le corps se prépare),
-- une action avec du poids, et un dépassement qui se pose. Le retour est le même geste à l'envers (GestureTimeline).
--
-- Poses : voir GestureTimeline.compile. Unités : studs et degrés ; temps en secondes. `reveal` : instant où la page
-- commence à prendre la place de l'objet. `object` : objet tenu, dessiné par client/ui/HeldObjects.
-- Repères utiles : sol à 4,7 sous les épaules, ceinture vers y = -1,9, yeux vers y = +0,9 ; bras tendu 1,8.

local PossessionCamera = require("../logic/PossessionCamera")

local GestureData = {}

export type Gesture = {
	id: string,
	object: string?,
	reveal: number,
	duration: number,
	closeOnHit: boolean, -- un joueur attaqué range tout d'un coup
	keys: { any },
	camera: PossessionCamera.Vue?, -- version longue : la caméra va aux yeux (drapeau marqueAvantBras)
}

-- Forme lâche de GestureTimeline.Object : les pièces n'ont pas toutes les mêmes champs.
export type Object = {
	modele: string?, -- vrai modèle (ObjetsTenusData.tenus), drapeau objets3D
	appear: number,
	gone: number?,
	open: { number },
	ecart: { number }?,
	fondu: number?,
	light: number?,
	stations: { any },
	parts: { any },
}

-- Mains qui tiennent une tige debout : poing vers l'avant, paume vers l'intérieur.
local GRIP_F = { 0, 0.1, -1 }

local gestures: { [string]: Gesture } = {
	-- La main gauche se lève à côté du visage, paume tournée vers soi : la marque s'allume.
	menu = {
		id = "menu",
		object = "mark",
		reveal = 0.1,
		duration = 0.34,
		closeOnHit = true,
		keys = {
			{ t = 0 },
			{
				t = 0.07,
				ease = { "Quad", "Out" },
				chest = { yaw = -5, lean = 5 },
				L = { -0.95, -1.35, -0.55, f = { 0, -0.4, -1 }, p = { 0.8, 0.2, 0.5 } },
			},
			{
				t = 0.24,
				ease = { "Cubic", "Out" },
				hips = { y = -0.03 },
				chest = { yaw = 9, lean = -4, tilt = 2 },
				head = { yaw = 14, lean = 2 },
				L = { -1.02, 0.12, -0.98, f = { -0.1, 1, -0.12 }, p = { 0.35, 0.05, 1 } },
			},
			{
				t = 0.34,
				chest = { yaw = 8, lean = -1 },
				L = { -1, 0.02, -1, f = { -0.1, 1, -0.2 }, p = { 0.35, 0.1, 1 } },
			},
		},
	},

	-- Rouleau : tiré du fourreau à la hanche gauche, amené devant soi, déroulé d'un coup sec.
	map = {
		id = "map",
		object = "scroll",
		reveal = 0.74,
		duration = 0.9,
		closeOnHit = true,
		keys = {
			{ t = 0 },
			{
				t = 0.14,
				ease = { "Quad", "Out" },
				hips = { yaw = 6, y = -0.12 },
				chest = { yaw = 22, lean = 9, tilt = 3 },
				head = { yaw = 14, lean = 20 },
				R = { -0.35, -1.42, -0.62, f = { -0.75, -0.6, 0.1 }, p = { -0.2, 0, 1 } },
				L = { -1.05, -1.5, -0.3 },
			},
			{
				t = 0.3,
				ease = { "Cubic", "InOut" },
				hips = { yaw = 0, y = -0.05 },
				chest = { yaw = 4, lean = 0, tilt = 0 },
				head = { yaw = 4, lean = 12 },
				R = { 0.24, -0.72, -1.12, f = GRIP_F, p = { -1, 0, 0 } },
				L = { -0.4, -0.86, -0.98, f = GRIP_F, p = { 1, 0, 0 } },
			},
			-- Les deux poings se serrent sur le rouleau : on arme le geste.
			{
				t = 0.46,
				ease = { "Quad", "Out" },
				hips = { y = -0.14 },
				chest = { lean = 8 },
				head = { yaw = 0, lean = 14 },
				R = { 0.2, -0.46, -1.14 },
				L = { -0.2, -0.46, -1.14 },
			},
			{
				t = 0.72,
				ease = { "Back", "Out" },
				hips = { y = -0.02 },
				chest = { lean = -6 },
				head = { lean = 2 },
				R = { 1.16, 0.2, -1.2 },
				L = { -1.16, 0.2, -1.2 },
			},
			{
				t = 0.9,
				hips = { y = -0.05 },
				chest = { lean = 1 },
				head = { lean = 9 },
				R = { 1.08, 0.08, -1.22 },
				L = { -1.08, 0.08, -1.22 },
			},
		},
	},

	-- Sac : décroché de l'épaule, posé un genou à terre, boucle défaite, rabat ouvert à deux mains.
	inventory = {
		id = "inventory",
		object = "satchel",
		reveal = 0.76,
		duration = 0.9,
		closeOnHit = true,
		keys = {
			{ t = 0 },
			{
				t = 0.12,
				ease = { "Quad", "Out" },
				hips = { y = -0.12 },
				chest = { yaw = 12, lean = 4, tilt = -4 },
				head = { yaw = 18, lean = 6 },
				R = { -0.62, -0.12, -0.55, f = { -0.7, 0.6, 0.1 }, p = { 0.1, 0, 1 } },
			},
			{
				t = 0.26,
				ease = { "Sine", "InOut" },
				hips = { y = -0.55, lean = 8 },
				chest = { yaw = -10, lean = 14, tilt = 0 },
				head = { yaw = -4, lean = 14 },
				R = { 0.2, -0.95, -1.3, f = { 0, -0.6, -0.9 }, p = { -1, -0.2, 0 } },
				L = { -0.7, -1.15, -0.9, f = { 0.2, -0.7, -0.8 }, p = { 1, 0, 0 } },
				feet = { R = { 0.55, 0.5, -14, 0, 28 }, L = { -0.5, -0.65, 6, 0, 0 } },
			},
			-- Le sac touche le sol : le corps encaisse, puis remonte d'un rien.
			{
				t = 0.42,
				ease = { "Quad", "In" },
				hips = { y = -1.34, lean = 16, z = 0.12 },
				chest = { yaw = 0, lean = 30 },
				head = { yaw = 0, lean = 8 },
				R = { world = { 0.36, 1.5, -1.42 }, f = { -0.15, -0.8, -0.6 }, p = { -1, -0.2, 0 } },
				L = { world = { -0.42, 1.44, -1.36 }, f = { 0.15, -0.8, -0.6 }, p = { 1, -0.2, 0 } },
				feet = { R = { 0.55, 0.92, -14, 0.02, 48 }, L = { -0.5, -0.72, 6, 0, 0 } },
			},
			{
				t = 0.54,
				ease = { "Quad", "Out" },
				hips = { y = -1.27 },
				chest = { lean = 26 },
				R = { world = { 0.13, 1.18, -1.62 }, f = { -0.3, -0.7, -0.7 }, p = { -1, 0, 0.2 } },
				L = { world = { -0.13, 1.14, -1.62 }, f = { 0.3, -0.7, -0.7 }, p = { 1, 0, 0.2 } },
			},
			-- La boucle cède d'un coup sec.
			{
				t = 0.64,
				ease = { "Back", "Out" },
				chest = { lean = 24, yaw = -3 },
				R = { world = { 0.3, 1.42, -1.5 } },
				L = { world = { -0.16, 1.2, -1.6 } },
			},
			{
				t = 0.82,
				ease = { "Cubic", "Out" },
				hips = { y = -1.24 },
				chest = { lean = 17, yaw = 0 },
				head = { lean = 20 },
				R = { world = { 0.62, 1.86, -1.2 }, f = { 0.1, 0.1, -1 }, p = { -0.4, 0.9, 0 } },
				L = { world = { -0.62, 1.84, -1.2 }, f = { -0.1, 0.1, -1 }, p = { 0.4, 0.9, 0 } },
			},
			{
				t = 0.9,
				chest = { lean = 19 },
				R = { world = { 0.6, 1.78, -1.22 } },
				L = { world = { -0.6, 1.76, -1.22 } },
			},
		},
	},

	-- Carnet : sorti de la ceinture, ouvert du pouce, la page cherchée du doigt.
	quests = {
		id = "quests",
		object = "journal",
		reveal = 0.72,
		duration = 0.9,
		closeOnHit = true,
		keys = {
			{ t = 0 },
			{
				t = 0.13,
				ease = { "Quad", "Out" },
				hips = { yaw = -5, y = -0.1 },
				chest = { yaw = -18, lean = 8, tilt = -3 },
				head = { yaw = -14, lean = 18 },
				L = { 0.35, -1.42, -0.6, f = { 0.75, -0.6, 0.1 }, p = { 0.2, 0, 1 } },
			},
			{
				t = 0.32,
				ease = { "Cubic", "InOut" },
				hips = { yaw = 0, y = -0.05 },
				chest = { yaw = 2, lean = 4, tilt = 0 },
				head = { yaw = 4, lean = 20 },
				L = { -0.34, -0.8, -1.12, f = { 0.5, 0.15, -0.85 }, p = { 0.2, 0.95, 0.3 } },
				R = { 0.42, -0.72, -1.06, f = { -0.5, 0.1, -0.85 }, p = { -0.6, -0.7, 0.3 } },
			},
			-- La couverture bascule.
			{
				t = 0.5,
				ease = { "Quad", "Out" },
				chest = { lean = 6, yaw = -3 },
				head = { yaw = -4, lean = 22 },
				R = { 0.92, -0.6, -1.08, f = { -0.1, 0.2, -1 }, p = { -0.4, 0.8, 0.3 } },
			},
			{
				t = 0.64,
				ease = { "Sine", "InOut" },
				chest = { yaw = 0 },
				head = { yaw = 0, lean = 22 },
				R = { 0.3, -0.34, -1.32, f = { -0.35, -0.1, -0.95 }, p = { -0.3, -0.9, 0.1 } },
			},
			-- Le doigt descend, s'arrête : trouvé.
			{
				t = 0.84,
				ease = { "Quad", "Out" },
				head = { lean = 25 },
				R = { 0.26, -0.62, -1.22, f = { -0.35, -0.3, -0.9 } },
			},
			{ t = 0.9, R = { 0.26, -0.58, -1.22 } },
		},
	},

	-- Regarder sa paume : la main droite tient le poignet, la marque flambe, les trois axes apparaissent.
	character = {
		id = "character",
		object = "palm",
		reveal = 0.66,
		duration = 0.9,
		closeOnHit = true,
		keys = {
			{ t = 0 },
			{
				t = 0.14,
				ease = { "Quad", "Out" },
				hips = { y = -0.1 },
				chest = { yaw = 4, lean = 8 },
				head = { yaw = 6, lean = 16 },
				L = { -0.72, -1.3, -0.7, f = { 0.3, -0.3, -1 }, p = { 0.6, 0.7, 0.2 } },
				R = { 0.62, -1.3, -0.62, f = { -0.6, -0.4, -0.8 }, p = { -0.8, 0.3, 0 } },
			},
			{
				t = 0.4,
				ease = { "Cubic", "InOut" },
				hips = { y = -0.04 },
				chest = { yaw = 6, lean = 3 },
				head = { yaw = 8, lean = 12 },
				L = { -0.2, -0.24, -1.16, f = { 0.05, 0.95, -0.35 }, p = { 0.05, 0.35, 0.95 } },
				R = { 0.16, -0.86, -1.02, f = { -0.95, 0.35, -0.15 }, p = { 0, 0.6, -0.8 } },
			},
			-- La marque flambe : un léger recul.
			{
				t = 0.6,
				ease = { "Back", "Out" },
				chest = { lean = -4 },
				head = { lean = 5 },
				L = { -0.2, -0.16, -1.28 },
				R = { 0.16, -0.78, -1.12 },
			},
			{
				t = 0.9,
				ease = { "Sine", "InOut" },
				chest = { lean = 2 },
				head = { lean = 10 },
				L = { -0.2, -0.22, -1.22 },
				R = { 0.16, -0.84, -1.06 },
			},
		},
	},

	-- Grimoire : lancé des deux mains, il flotte, s'ouvre seul, ses pages tournent.
	classes = {
		id = "classes",
		object = "grimoire",
		reveal = 0.72,
		duration = 0.9,
		closeOnHit = true,
		keys = {
			{ t = 0 },
			{
				t = 0.16,
				ease = { "Quad", "Out" },
				hips = { y = -0.2 },
				chest = { lean = 14 },
				head = { lean = 14 },
				R = { 0.42, -1.4, -0.8, f = { -0.2, -0.2, -1 }, p = { -0.3, 1, 0 } },
				L = { -0.42, -1.4, -0.8, f = { 0.2, -0.2, -1 }, p = { 0.3, 1, 0 } },
			},
			{
				t = 0.38,
				ease = { "Back", "Out" },
				hips = { y = 0 },
				chest = { lean = -7 },
				head = { lean = -4 },
				R = { 0.66, -0.52, -1.2, f = { 0.1, 0.35, -1 }, p = { -0.25, 1, 0.3 } },
				L = { -0.66, -0.52, -1.2, f = { -0.1, 0.35, -1 }, p = { 0.25, 1, 0.3 } },
			},
			{
				t = 0.66,
				ease = { "Sine", "InOut" },
				hips = { y = -0.06 },
				chest = { lean = 0 },
				head = { lean = 6 },
				R = { 0.98, -0.78, -1.02, f = { 0.3, 0.1, -1 }, p = { -0.35, 1, 0.1 } },
				L = { -0.98, -0.78, -1.02, f = { -0.3, 0.1, -1 }, p = { 0.35, 1, 0.1 } },
			},
			{
				t = 0.9,
				chest = { lean = 1 },
				head = { lean = 8 },
				R = { 0.96, -0.86, -1.02 },
				L = { -0.96, -0.86, -1.02 },
			},
		},
	},

	-- Établi : les deux mains s'y posent, le poids descend, le marteau s'allume.
	forge = {
		id = "forge",
		object = "hammer",
		reveal = 0.7,
		duration = 0.88,
		closeOnHit = true,
		keys = {
			{ t = 0 },
			{
				t = 0.16,
				ease = { "Quad", "Out" },
				hips = { y = -0.04 },
				chest = { lean = -6 },
				head = { lean = 2 },
				R = { 0.82, -0.7, -0.92, f = { 0, 0.4, -1 }, p = { 0, -1, -0.4 } },
				L = { -0.82, -0.7, -0.92, f = { 0, 0.4, -1 }, p = { 0, -1, -0.4 } },
			},
			-- Les paumes frappent le bois.
			{
				t = 0.36,
				ease = { "Quad", "In" },
				hips = { y = -0.2, lean = 6, z = 0.1 },
				chest = { lean = 20 },
				head = { lean = 14 },
				R = { world = { 0.86, 3, -1.55 }, f = { 0.1, 0, -1 }, p = { 0, -1, 0 } },
				L = { world = { -0.86, 3, -1.55 }, f = { -0.1, 0, -1 }, p = { 0, -1, 0 } },
				feet = { R = { 0.6, 0.35, -12, 0, 0 }, L = { -0.55, -0.4, 6, 0, 0 } },
			},
			{ t = 0.46, ease = { "Quad", "Out" }, hips = { y = -0.26 }, chest = { lean = 23 } },
			-- L'outil s'éclaire : le regard y va.
			{
				t = 0.7,
				ease = { "Sine", "InOut" },
				hips = { y = -0.16 },
				chest = { lean = 16, yaw = -4 },
				head = { yaw = -6, lean = 18 },
			},
			{ t = 0.88, chest = { lean = 17, yaw = 0 }, head = { yaw = 0, lean = 18 } },
		},
	},

	-- Étal : on soulève la toile d'une main, on se penche pour voir dessous.
	market = {
		id = "market",
		object = "cloth",
		reveal = 0.68,
		duration = 0.88,
		closeOnHit = true,
		keys = {
			{ t = 0 },
			{
				t = 0.16,
				ease = { "Quad", "Out" },
				hips = { y = -0.16, yaw = 3 },
				chest = { lean = 18, yaw = 8 },
				head = { lean = 12, yaw = 0 },
				R = {
					world = { 0.62, 2.72, -1.55 },
					f = { -0.1, -0.5, -0.9 },
					p = { -0.2, -0.9, 0.3 },
				},
				L = { world = { -0.8, 2.9, -1.15 }, f = { 0, -0.3, -1 }, p = { 0.1, -1, 0 } },
			},
			-- Les doigts pincent la toile.
			{
				t = 0.28,
				ease = { "Quad", "InOut" },
				hips = { y = -0.22 },
				chest = { lean = 21 },
				R = {
					world = { 0.62, 2.62, -1.68 },
					f = { 0, -0.8, -0.6 },
					p = { -0.2, -0.5, 0.8 },
				},
			},
			{
				t = 0.6,
				ease = { "Cubic", "Out" },
				hips = { y = -0.06, yaw = -4 },
				chest = { lean = 7, yaw = -12, tilt = 6 },
				head = { lean = 20, yaw = 10, tilt = -4 },
				R = {
					world = { 1.12, 5.05, -1.5 },
					f = { 0.1, 0.8, -0.7 },
					p = { -0.6, -0.5, -0.5 },
				},
				L = { world = { -0.8, 2.95, -1.2 } },
			},
			{
				t = 0.88,
				hips = { y = -0.1 },
				chest = { lean = 10, yaw = -9, tilt = 6 },
				head = { lean = 24, yaw = 8, tilt = -4 },
				R = { world = { 1.08, 4.9, -1.5 } },
			},
		},
	},

	-- Tableau des contrats : la main monte, arrache la feuille du clou, la ramène sous les yeux.
	contracts = {
		id = "contracts",
		object = "sheet",
		reveal = 0.7,
		duration = 0.88,
		closeOnHit = true,
		keys = {
			{ t = 0 },
			{
				t = 0.2,
				ease = { "Quad", "Out" },
				hips = { y = 0.02, yaw = 5 },
				chest = { lean = -4, yaw = 14, tilt = 5 },
				head = { lean = -16, yaw = -8 },
				R = { 0.5, 0.86, -1.34, f = { -0.05, 0.8, -0.6 }, p = { -0.1, -0.5, -0.9 } },
				feet = { R = { 0.45, 0.2, -8, 0.05, 14 }, L = { -0.5, -0.25, 8, 0, 0 } },
			},
			-- Petite retenue : le clou résiste.
			{ t = 0.32, ease = { "Quad", "InOut" }, chest = { lean = 1 }, R = { 0.5, 0.74, -1.3 } },
			{
				t = 0.48,
				ease = { "Cubic", "Out" },
				hips = { y = -0.1, yaw = -4 },
				chest = { lean = 4, yaw = -10, tilt = 0 },
				head = { lean = 4, yaw = 6 },
				R = { 0.72, -0.35, -0.98, f = { -0.35, 0.5, -0.8 }, p = { -0.7, -0.4, 0.5 } },
				L = { -0.66, -0.7, -0.98, f = { 0.3, 0.3, -0.9 }, p = { 0.8, 0.2, 0.4 } },
				feet = { R = { 0.5, 0.05, -8, 0, 0 }, L = { -0.5, -0.12, 8, 0, 0 } },
			},
			{
				t = 0.7,
				ease = { "Back", "Out" },
				hips = { y = -0.04, yaw = 0 },
				chest = { lean = 2, yaw = 0 },
				head = { lean = 13, yaw = 0 },
				R = { 0.6, -0.42, -1.24, f = { -0.4, 0.45, -0.85 }, p = { -0.8, 0, 0.5 } },
				L = { -0.6, -0.42, -1.24, f = { 0.4, 0.45, -0.85 }, p = { 0.8, 0, 0.5 } },
			},
			{
				t = 0.88,
				chest = { lean = 3 },
				R = { 0.6, -0.48, -1.22 },
				L = { -0.6, -0.48, -1.22 },
			},
		},
	},
}

---------------------------------------------------------------------------------------------------
-- Objets tenus (type : GestureTimeline.Object). x : largeur, y : hauteur, z : vers celui qui lit. Couleurs :
-- Palette.object. Une pièce `screen` est la surface qui devient la page.

local function lines(count: number, width: number, top: number, step: number, z: number): { any }
	local list = {}
	for i = 1, count do
		-- Longueurs inégales : une vraie écriture, pas une grille.
		local w = width * (if i == count then 0.5 elseif i % 2 == 0 then 0.86 else 1)
		table.insert(list, {
			size = { w, 0.025, 0.01 },
			at = { (w - width) / 2, top - (i - 1) * step, z },
			color = "parchmentInk",
		})
	end
	return list
end

local function join(...: { any }): { any }
	local out = {}
	for _, list in { ... } do
		for _, value in list do
			table.insert(out, value)
		end
	end
	return out
end

local function book(cover: string, w: number, h: number, thick: number, leaves: number): { any }
	-- Reliure sur l'axe y ; la moitié gauche et la droite tournent autour d'elle. Fermé : tout est replié à droite.
	local half = w / 2
	local parts: { any } = {
		{
			size = { 0.07, h, thick },
			color = "leatherDark",
			at = { 0, 0, -0.02 },
			openSize = { 0.16, h, 0.05 },
		},
		{ size = { w, h, 0.05 }, color = cover, at = { half, 0, -thick / 2 } },
		{
			size = { w, h, 0.05 },
			color = cover,
			at = { -half, 0, -thick / 2 },
			rot = { 0, 179, 0 },
			openRot = { 0, 0, 0 },
		},
		{
			size = { w * 0.94, h * 0.93, thick * 0.7 },
			color = "page",
			at = { half * 0.96, 0, 0 },
			screen = true,
		},
		{
			size = { w * 0.94, h * 0.93, 0.03 },
			color = "page",
			at = { -half * 0.96, 0, 0 },
			openAt = { -half * 0.96, 0, -thick / 2 + 0.05 },
			rot = { 0, 178, 0 },
			openRot = { 0, 0, 0 },
			openSize = { w * 0.94, h * 0.93, thick * 0.5 },
			screen = true,
		},
		-- Fermoir de laiton et coins : l'objet a été fabriqué par quelqu'un.
		{
			size = { 0.06, 0.16, thick + 0.1 },
			color = "brass",
			at = { w, 0, 0 },
			openSize = { 0.06, 0.16, 0.06 },
			openAt = { w, 0, -thick / 2 },
		},
		{
			size = { 0.14, 0.14, 0.07 },
			color = "brass",
			at = { w - 0.06, h / 2 - 0.06, -thick / 2 },
		},
		{
			size = { 0.14, 0.14, 0.07 },
			color = "brass",
			at = { w - 0.06, -h / 2 + 0.06, -thick / 2 },
		},
	}
	for i = 1, leaves do
		table.insert(parts, {
			size = { w * 0.9, h * 0.9, 0.012 },
			color = if i % 2 == 0 then "pageEdge" else "page",
			at = { -half * 0.94, 0, 0.02 + i * 0.012 },
			rot = { 0, 177, 0 },
			openRot = { 0, 4 + i * 5, 0 },
			delay = 0.05 * i,
		})
	end
	return parts
end

local objects: { [string]: Object } = {
	-- La marque : une fêlure de lumière dans la paume gauche.
	mark = {
		appear = 0.06,
		open = { 0.06, 0.24 },
		light = 7,
		stations = { { t = 0, on = "L", at = { 0.24, -0.02, 0 } } },
		parts = {
			{
				size = { 0.02, 0.05, 0.05 },
				openSize = { 0.04, 0.14, 0.12 },
				color = "mark",
				openColor = "markCore",
				glow = true,
			},
			{
				size = { 0.02, 0.04, 0.02 },
				openSize = { 0.035, 0.34, 0.045 },
				openAt = { 0, 0.16, 0.05 },
				rot = { 18, 0, 0 },
				color = "mark",
				glow = true,
			},
			{
				size = { 0.02, 0.04, 0.02 },
				openSize = { 0.035, 0.3, 0.04 },
				openAt = { 0, -0.14, 0.02 },
				rot = { -24, 0, 0 },
				color = "mark",
				glow = true,
			},
			{
				size = { 0.02, 0.02, 0.04 },
				openSize = { 0.035, 0.035, 0.26 },
				openAt = { 0, 0.03, -0.13 },
				rot = { 30, 0, 0 },
				color = "mark",
				glow = true,
			},
		},
	},
	-- Même marque, plus vive : trois axes de lumière s'élèvent de la paume.
	palm = {
		appear = 0.2,
		open = { 0.36, 0.6 },
		light = 9,
		stations = { { t = 0, on = "L", at = { 0.24, 0, 0 } } },
		parts = {
			{
				size = { 0.02, 0.08, 0.06 },
				openSize = { 0.05, 0.18, 0.15 },
				color = "mark",
				openColor = "markCore",
				glow = true,
			},
			{
				size = { 0.03, 0.1, 0.03 },
				openSize = { 0.035, 0.36, 0.05 },
				openAt = { 0, 0.16, 0.05 },
				rot = { 18, 0, 0 },
				color = "mark",
				glow = true,
			},
			{
				size = { 0.03, 0.1, 0.03 },
				openSize = { 0.035, 0.32, 0.05 },
				openAt = { 0, -0.15, 0.02 },
				rot = { -24, 0, 0 },
				color = "mark",
				glow = true,
			},
			-- Voile de lumière : c'est lui qui devient la page.
			{
				size = { 0.02, 0.1, 0.1 },
				openSize = { 0.02, 1.05, 1.2 },
				openAt = { 0.5, 0.34, 0 },
				color = "mark",
				clear = 1,
				openClear = 0.72,
				glow = true,
				screen = true,
			},
			{
				size = { 0.03, 0.02, 0.02 },
				openSize = { 0.035, 1.0, 0.035 },
				openAt = { 0.52, 0.36, 0 },
				color = "markCore",
				glow = true,
				delay = 0.02,
			},
			{
				size = { 0.03, 0.02, 0.02 },
				openSize = { 0.035, 0.72, 0.035 },
				openAt = { 0.52, 0.24, 0.26 },
				openRot = { 52, 0, 0 },
				color = "markCore",
				glow = true,
				delay = 0.05,
			},
			{
				size = { 0.03, 0.02, 0.02 },
				openSize = { 0.035, 0.72, 0.035 },
				openAt = { 0.52, 0.24, -0.26 },
				openRot = { -52, 0, 0 },
				color = "markCore",
				glow = true,
				delay = 0.08,
			},
		},
	},
	-- Rouleau de parchemin : deux bâtons, la feuille se tend entre les poings.
	scroll = {
		modele = "carte",
		appear = 0.14,
		open = { 0.46, 0.72 },
		stations = {
			{ t = 0.14, on = "R", at = { 0, 0, -0.1 }, rot = { 20, 0, 60 } },
			{ t = 0.3, on = "mid", at = { 0, 0.05, 0.02 } },
		},
		parts = join({
			{
				size = { 0.05, 1.5, 0.02 },
				along = 0,
				stretch = 1,
				color = "parchment",
				at = { 0, 0, -0.02 },
				screen = true,
			},
			{
				size = { 0.05, 0.06, 0.03 },
				along = 0,
				stretch = 1,
				color = "parchmentEdge",
				at = { 0, 0.74, -0.015 },
			},
			{
				size = { 0.05, 0.06, 0.03 },
				along = 0,
				stretch = 1,
				color = "parchmentEdge",
				at = { 0, -0.74, -0.015 },
			},
			-- Rouleaux : épais au départ, ils se vident en se déroulant.
			{
				size = { 1.52, 0.3, 0.3 },
				openSize = { 1.52, 0.17, 0.17 },
				shape = "cylinder",
				rot = { 0, 0, 90 },
				color = "parchmentEdge",
				along = 0.5,
			},
			{
				size = { 1.52, 0.3, 0.3 },
				openSize = { 1.52, 0.17, 0.17 },
				shape = "cylinder",
				rot = { 0, 0, 90 },
				color = "parchmentEdge",
				along = -0.5,
			},
			{
				size = { 1.86, 0.11, 0.11 },
				shape = "cylinder",
				rot = { 0, 0, 90 },
				color = "woodDark",
				along = 0.5,
			},
			{
				size = { 1.86, 0.11, 0.11 },
				shape = "cylinder",
				rot = { 0, 0, 90 },
				color = "woodDark",
				along = -0.5,
			},
			-- Côtes, route et rose des vents, à l'encre.
			{
				size = { 0.02, 0.03, 0.01 },
				along = -0.16,
				stretch = 0.3,
				color = "parchmentInk",
				at = { 0, 0.3, 0 },
				openRot = { 0, 0, 0 },
			},
			{
				size = { 0.02, 0.03, 0.01 },
				along = -0.02,
				stretch = 0.22,
				color = "parchmentInk",
				at = { 0, 0.08, 0 },
			},
			{
				size = { 0.02, 0.03, 0.01 },
				along = -0.2,
				stretch = 0.2,
				color = "parchmentInk",
				at = { 0, -0.18, 0 },
			},
			{
				size = { 0.02, 0.03, 0.01 },
				along = 0.05,
				stretch = 0.26,
				color = "parchmentInk",
				at = { 0, -0.4, 0 },
			},
			{ size = { 0.02, 0.36, 0.01 }, along = 0.28, color = "wax", at = { 0, 0.22, 0 } },
			{
				size = { 0.02, 0.03, 0.01 },
				along = 0.28,
				stretch = 0.13,
				color = "wax",
				at = { 0, 0.22, 0 },
			},
		}),
	},
	-- Sacoche de cuir : de l'épaule au sol, le rabat bascule en arrière.
	satchel = {
		modele = "sac",
		appear = 0.1,
		open = { 0.62, 0.82 },
		stations = {
			{ t = 0.12, on = "R", at = { 0, -0.5, 0.1 }, rot = { 0, 0, 0 } },
			{ t = 0.42, on = "body", at = { 0, 0.52, -1.85 }, rot = { 14, 0, 0 } },
		},
		parts = {
			{ size = { 1.5, 0.95, 0.62 }, color = "leather" },
			{ size = { 1.54, 0.12, 0.66 }, color = "leatherDark", at = { 0, -0.45, 0 } },
			{ size = { 0.12, 0.9, 0.66 }, color = "leatherDark", at = { 0.72, 0, 0 } },
			{ size = { 0.12, 0.9, 0.66 }, color = "leatherDark", at = { -0.72, 0, 0 } },
			-- Intérieur visible une fois ouvert.
			{
				size = { 1.32, 0.04, 0.48 },
				color = "clothFold",
				at = { 0, 0.47, 0 },
				screen = true,
			},
			-- Rabat : charnière derrière, en haut.
			{
				size = { 1.56, 0.07, 0.72 },
				color = "leatherDark",
				pivot = { 0, 0.5, -0.33 },
				at = { 0, 0, 0.36 },
				openRot = { -118, 0, 0 },
			},
			{
				size = { 1.56, 0.62, 0.07 },
				color = "leatherDark",
				pivot = { 0, 0.5, -0.33 },
				at = { 0, -0.3, 0.7 },
				openRot = { -118, 0, 0 },
			},
			{
				size = { 0.26, 0.24, 0.06 },
				color = "brass",
				pivot = { 0, 0.5, -0.33 },
				at = { 0, -0.46, 0.76 },
				openRot = { -118, 0, 0 },
			},
			{
				size = { 0.16, 0.5, 0.05 },
				color = "leather",
				pivot = { 0, 0.5, -0.33 },
				at = { 0, -0.24, 0.75 },
				openRot = { -118, 0, 0 },
			},
			-- Poche et bretelle.
			{ size = { 0.6, 0.42, 0.12 }, color = "leatherDark", at = { 0, -0.2, 0.34 } },
			{
				size = { 0.1, 1.1, 0.12 },
				color = "leather",
				pivot = { 0.7, 0.4, 0 },
				at = { 0, 0.5, 0 },
				rot = { 0, 0, 22 },
				openRot = { 0, 0, -158 },
			},
			{
				size = { 0.1, 1.1, 0.12 },
				color = "leather",
				pivot = { -0.7, 0.4, 0 },
				at = { 0, 0.5, 0 },
				rot = { 0, 0, -22 },
				openRot = { 0, 0, 158 },
			},
			-- Ce qui dépasse : une fiole et un rouleau.
			{
				size = { 0.16, 0.34, 0.16 },
				color = "leatherBlue",
				at = { -0.38, 0.3, 0 },
				openAt = { -0.38, 0.58, 0 },
				delay = 0.03,
			},
			{
				size = { 0.5, 0.14, 0.14 },
				shape = "cylinder",
				color = "parchment",
				at = { 0.34, 0.3, 0 },
				openAt = { 0.34, 0.6, 0 },
				rot = { 0, 20, 62 },
				delay = 0.03,
			},
		},
	},
	journal = {
		modele = "carnet",
		appear = 0.13,
		open = { 0.34, 0.54 },
		stations = {
			{ t = 0.13, on = "L", at = { 0.3, -0.1, -0.1 }, rot = { 0, 0, 40 } },
			{ t = 0.32, on = "mid", at = { -0.1, 0.2, 0.08 }, rot = { -8, 0, 0 } },
		},
		parts = join(book("leatherBlue", 0.62, 0.86, 0.16, 2), {
			{ size = { 0.05, 0.4, 0.02 }, color = "wax", at = { 0.1, -0.52, 0 } },
		}),
	},
	grimoire = {
		modele = "grimoire",
		appear = 0.16,
		open = { 0.4, 0.62 },
		light = 6,
		stations = {
			{ t = 0.16, on = "mid", at = { 0, 0, 0 }, rot = { -40, 0, 0 } },
			{ t = 0.4, on = "mid", at = { 0, 0.66, -0.2 }, rot = { 0, 0, 0 } },
			{ t = 0.66, on = "mid", at = { 0, 0.92, -0.25 }, rot = { -6, 0, 0 } },
			{ t = 0.9, on = "mid", at = { 0, 0.88, -0.25 }, rot = { -6, 0, 0 } },
		},
		parts = join(book("leatherRed", 0.84, 1.16, 0.26, 5), {
			{
				size = { 0.2, 0.2, 0.06 },
				rot = { 0, 0, 45 },
				color = "mark",
				at = { 0.42, 0, -0.17 },
				glow = true,
			},
		}),
	},
	-- Marteau posé sur l'établi : le fer rougit quand les mains se posent.
	hammer = {
		modele = "marteau_pose",
		appear = 0.02,
		open = { 0.4, 0.68 },
		light = 7,
		stations = { { t = 0, on = "body", at = { 0, 2.86, -2.35 }, rot = { 0, 24, 0 } } },
		parts = {
			{
				size = { 1.2, 0.13, 0.13 },
				shape = "cylinder",
				color = "wood",
				at = { 0.1, 0.1, 0 },
			},
			{
				size = { 0.34, 0.16, 0.16 },
				shape = "cylinder",
				color = "leatherDark",
				at = { 0.5, 0.1, 0 },
			},
			{
				size = { 0.32, 0.34, 0.8 },
				color = "iron",
				openColor = "ironHot",
				at = { -0.5, 0.17, 0 },
				glow = true,
			},
			{
				size = { 0.38, 0.4, 0.12 },
				color = "iron",
				openColor = "ironHot",
				at = { -0.5, 0.17, 0.4 },
				glow = true,
			},
			{ size = { 0.38, 0.4, 0.12 }, color = "iron", at = { -0.5, 0.17, -0.4 } },
			{ size = { 0.12, 0.42, 0.14 }, color = "brass", at = { -0.5, 0.19, 0 } },
			-- Feuille de croquis sous l'outil : la surface qui devient la page.
			{
				size = { 1.5, 0.9, 0.02 },
				rot = { -90, 0, 0 },
				color = "parchment",
				at = { 0, 0.015, 0 },
				screen = true,
			},
		},
	},
	-- Toile d'étal : cinq lés cousus, tendus de la table à la main levée.
	cloth = {
		appear = 0.04,
		open = { 0.3, 0.6 },
		stations = { { t = 0, on = "mid", at = { 0, 0, -0.12 } } },
		parts = {
			{
				size = { 0.1, 1.5, 0.05 },
				along = -0.4,
				stretch = 0.21,
				color = "cloth",
				at = { 0, -0.1, 0 },
				openAt = { 0, -0.18, 0 },
				screen = true,
			},
			{
				size = { 0.1, 1.5, 0.05 },
				along = -0.2,
				stretch = 0.21,
				color = "clothFold",
				at = { 0, -0.12, -0.05 },
				openAt = { 0, -0.34, -0.1 },
				screen = true,
			},
			{
				size = { 0.1, 1.5, 0.05 },
				along = 0,
				stretch = 0.21,
				color = "cloth",
				at = { 0, -0.12, 0 },
				openAt = { 0, -0.4, -0.04 },
				screen = true,
			},
			{
				size = { 0.1, 1.5, 0.05 },
				along = 0.2,
				stretch = 0.21,
				color = "clothFold",
				at = { 0, -0.12, -0.05 },
				openAt = { 0, -0.34, -0.1 },
				screen = true,
			},
			{
				size = { 0.1, 1.5, 0.05 },
				along = 0.4,
				stretch = 0.21,
				color = "cloth",
				at = { 0, -0.1, 0 },
				openAt = { 0, -0.18, 0 },
				screen = true,
			},
			{
				size = { 0.1, 0.07, 0.07 },
				along = 0,
				stretch = 1,
				color = "rope",
				at = { 0, -0.86, 0 },
				openAt = { 0, -1.06, 0 },
			},
		},
	},
	-- Contrat : une feuille arrachée, son cachet de cire et le trou du clou.
	sheet = {
		modele = "contrat",
		appear = 0.02,
		open = { 0.48, 0.7 },
		stations = {
			{ t = 0, on = "body", at = { 0.5, 5.65, -1.85 } },
			{ t = 0.3, on = "body", at = { 0.5, 5.6, -1.85 }, rot = { 6, 0, 2 } },
			{ t = 0.5, on = "mid", at = { 0.5, 0.2, 0 }, rot = { 10, 0, -14 } },
			{ t = 0.7, on = "mid", at = { 0, 0.1, 0.02 } },
		},
		parts = join({
			{
				size = { 1.14, 1.5, 0.025 },
				color = "parchment",
				at = { 0, 0, -0.02 },
				screen = true,
			},
			{ size = { 1.14, 0.05, 0.03 }, color = "parchmentEdge", at = { 0, 0.73, -0.018 } },
			{ size = { 0.7, 0.07, 0.012 }, color = "parchmentInk", at = { 0, 0.54, 0 } },
			{
				size = { 0.07, 0.07, 0.03 },
				shape = "ball",
				color = "iron",
				at = { 0, 0.66, 0.01 },
				openClear = 1,
			},
			{
				size = { 0.24, 0.24, 0.05 },
				color = "wax",
				at = { 0.36, -0.54, 0.01 },
				rot = { 0, 0, 20 },
			},
			{
				size = { 0.24, 0.24, 0.05 },
				color = "wax",
				at = { 0.36, -0.54, 0.01 },
				rot = { 0, 0, 65 },
			},
		}, lines(6, 0.86, 0.32, 0.12, 0)),
	},
}
GestureData.objects = objects

GestureData.gestures = gestures

---------------------------------------------------------------------------------------------------
-- Drapeau `marqueAvantBras` : la marque se lit sur l'avant-bras, la carte sort du sac. Mêmes identifiants que les
-- gestes qu'ils remplacent : le serveur et les autres joueurs n'ont rien à apprendre.

local gestesMarque: { [string]: Gesture } = {
	-- L'avant-bras gauche monte devant les yeux, l'autre main vient toucher la marque.
	menu = {
		id = "menu",
		object = "marqueBras",
		reveal = 0.4,
		duration = 0.55,
		closeOnHit = true,
		camera = { debut = 0.03, fin = 0.36, cible = "marque", bas = 7, recul = 0, avancee = 0.22 },
		keys = {
			{ t = 0 },
			-- Le bras part de la hanche : l'épaule charge.
			{
				t = 0.07,
				ease = { "Quad", "Out" },
				hips = { y = -0.09 },
				chest = { yaw = -6, lean = 6 },
				head = { yaw = -4, lean = 6 },
				L = { -0.92, -1.5, -0.6, f = { 0.1, -0.5, -1 }, p = { 0.9, 0.2, 0.4 } },
			},
			{
				t = 0.24,
				ease = { "Cubic", "Out" },
				hips = { y = -0.02 },
				chest = { yaw = -8, lean = -2, tilt = 2 },
				head = { yaw = 16, lean = 8 },
				L = { 0.12, 0.02, -1.5, f = { 0.55, 0.75, -0.45 }, p = { 0, 0.5, 0.9 } },
				R = { 0.7, -1.2, -0.8, f = { -0.4, -0.2, -1 }, p = { -0.9, 0, 0.2 } },
			},
			-- La main droite arrive sur la marque : le bras cède un peu sous le doigt.
			{
				t = 0.42,
				ease = { "Cubic", "Out" },
				hips = { y = -0.04 },
				chest = { yaw = -12, lean = 2, tilt = 0 },
				head = { yaw = 20, lean = 18 },
				L = { 0.08, -0.2, -1.46 },
				R = { 0.42, -0.62, -1.08, f = { -0.85, 0.35, -0.3 }, p = { -0.2, -0.6, -0.8 } },
			},
			{
				t = 0.55,
				ease = { "Sine", "InOut" },
				L = { 0.08, -0.17, -1.46 },
				R = { 0.5, -0.68, -1.04 },
			},
		},
	},

	-- La main droite passe par-dessus l'épaule, tire le rouleau du sac ; les deux poings le déroulent.
	map = {
		id = "map",
		object = "rouleauSac",
		reveal = 0.78,
		duration = 0.9,
		closeOnHit = true,
		camera = { debut = 0.34, fin = 0.74, cible = "mains", bas = 0, recul = 0.85, avancee = 0.1 },
		keys = {
			{ t = 0 },
			{
				t = 0.1,
				ease = { "Quad", "Out" },
				hips = { y = -0.1 },
				chest = { yaw = 8, lean = 8, tilt = 0 },
				head = { yaw = -8, lean = 4 },
				R = { 1.15, -0.5, -0.75, f = { 0.2, 0.6, -0.8 }, p = { -0.9, 0.1, -0.3 } },
			},
			-- La main plonge dans le sac, derrière l'épaule.
			{
				t = 0.26,
				ease = { "Quad", "InOut" },
				hips = { yaw = -4, y = -0.06 },
				chest = { yaw = -16, lean = 6, tilt = -5 },
				head = { yaw = -20, lean = 8 },
				R = { 0.72, 0.62, 0.42, f = { 0, -0.2, 1 }, p = { -0.9, -0.3, 0 } },
				L = { -0.85, -1.2, -0.75, f = { 0.2, -0.4, -1 }, p = { 1, 0, 0 } },
			},
			-- Le rouleau vient, haut, puis passe devant.
			{
				t = 0.36,
				ease = { "Back", "Out" },
				chest = { yaw = -8, lean = 0, tilt = -2 },
				head = { yaw = -8, lean = 4 },
				R = { 0.92, 0.98, -0.3, f = { 0, 1, 0 }, p = { -1, 0, 0 } },
			},
			{
				t = 0.52,
				ease = { "Cubic", "InOut" },
				hips = { yaw = 0, y = -0.13 },
				chest = { yaw = 0, lean = 8, tilt = 0 },
				head = { yaw = 0, lean = 14 },
				R = { 0.2, -0.42, -1.14, f = GRIP_F, p = { -1, 0, 0 } },
				L = { -0.2, -0.42, -1.14, f = GRIP_F, p = { 1, 0, 0 } },
			},
			{
				t = 0.76,
				ease = { "Back", "Out" },
				hips = { y = -0.02 },
				chest = { lean = -6 },
				head = { lean = 4 },
				R = { 1.16, 0.16, -1.2 },
				L = { -1.16, 0.16, -1.2 },
			},
			{
				t = 0.9,
				hips = { y = -0.05 },
				chest = { lean = 1 },
				head = { lean = 9 },
				R = { 1.08, 0.06, -1.22 },
				L = { -1.08, 0.06, -1.22 },
			},
		},
	},
}

local objetsMarque: { [string]: Object } = {
	-- Seulement la lueur du cœur : les traits sont posés par MarqueBras (six dessins).
	marqueBras = {
		appear = 0.1,
		open = { 0.16, 0.42 },
		light = 6,
		stations = { { t = 0, on = "LA", at = { 0, -0.42, -0.27 } } },
		parts = {
			{
				size = { 0.02, 0.02, 0.02 },
				openSize = { 0.09, 0.09, 0.03 },
				rot = { 0, 0, 45 },
				color = "mark",
				openColor = "markCore",
				glow = true,
			},
		},
	},
}

-- Le sac reste au dos le temps du geste ; le rouleau est celui de la carte, sorti par le haut.
do
	local parts: { any } = {}
	for _, piece in objects.scroll.parts do
		table.insert(parts, table.clone(piece))
	end
	local function sac(piece: any)
		piece.on = "UT"
		table.insert(parts, piece)
	end
	sac({ size = { 1.05, 1.15, 0.42 }, at = { 0, -0.1, 0.66 }, color = "leather" })
	sac({ size = { 1.12, 0.42, 0.48 }, at = { 0, 0.36, 0.67 }, color = "leatherDark" })
	sac({ size = { 0.72, 0.42, 0.16 }, at = { 0, -0.34, 0.93 }, color = "leatherDark" })
	sac({ size = { 0.14, 0.18, 0.06 }, at = { 0, 0.12, 0.93 }, color = "brass" })
	sac({ size = { 0.14, 1.5, 0.06 }, at = { 0.5, 0.05, -0.46 }, color = "leatherDark" })
	sac({ size = { 0.14, 1.5, 0.06 }, at = { -0.5, 0.05, -0.46 }, color = "leatherDark" })
	sac({ size = { 0.14, 0.06, 1 }, at = { 0.5, 0.8, 0.02 }, color = "leatherDark" })
	sac({ size = { 0.14, 0.06, 1 }, at = { -0.5, 0.8, 0.02 }, color = "leatherDark" })
	objetsMarque.rouleauSac = {
		modele = "carte_du_sac",
		appear = 0,
		open = { 0.52, 0.76 },
		ecart = { 0.44, 0.52 },
		fondu = 0.08,
		stations = {
			{ t = 0.2, on = "UT", at = { 0.3, 0.2, 0.62 }, rot = { 180, 0, 8 } },
			{ t = 0.28, on = "R", at = { 0, 0, -0.1 }, rot = { -90, 0, 0 } },
			{ t = 0.4, on = "R", at = { 0, 0, -0.1 }, rot = { -90, 0, 0 } },
			{ t = 0.52, on = "mid", at = { 0, 0.05, 0.02 } },
		},
		parts = parts,
	}
end

GestureData.marque = { gestes = gestesMarque, objets = objetsMarque }

-- Remplace les gestes `menu` et `map`. Appelé une fois au démarrage, seulement si le drapeau est allumé.
function GestureData.installerMarque()
	for id, geste in gestesMarque do
		gestures[id] = geste
	end
	for id, objet in objetsMarque do
		objects[id] = objet
	end
end

-- Page ou interface → geste. Une page absente s'ouvre sans geste (réglages, test, arsenal).
GestureData.byPage = {
	menu = "menu",
	emotes = "menu",
	map = "map",
	inventory = "inventory",
	quests = "quests",
	achievements = "quests",
	character = "character",
	characterSheet = "character",
	destiny = "character",
	classes = "classes",
	forge = "forge",
	workshop = "forge",
	market = "market",
	shop = "market",
	contracts = "contracts",
} :: { [string]: string }

function GestureData.forPage(page: string): Gesture?
	local id = GestureData.byPage[page]
	return if id then gestures[id] else nil
end

return GestureData
