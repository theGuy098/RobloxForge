--!strict
-- Le corps du forgeron, geste par geste (plan directeur §15.4) : poses, outils et instants utiles. Mêmes conventions que
-- GestureData ; lues par GestureTimeline.compile et dessinées par client/controllers/ForgeController.
-- Repères : dessus de l'enclume vers 2,6 studs du sol ; épaules à 4,7 ; le joueur est face à l'enclume (avant = -z).
-- Un outil sort du poing du côté du pouce (axe -z de la main).

local ForgeAnimData = {}

export type Geste = {
	id: string,
	duree: number, -- durée d'un tour (s)
	boucle: number?, -- la boucle repart de cet instant ; absent : joué une fois, puis tenu
	impact: number?, -- instant du choc dans la boucle, après l'entrée (s)
	objets: { string },
	keys: { any },
}

-- Pince tenue en avant, poing fermé, pouce vers la lame.
local PINCE = { f = { 0, -1, -0.08 }, p = { 0.94, 0, 0.34 } }
local PLACE_LAME = { -0.52, 2.78, -0.72 }

local function pince(change: { number }?): any
	return { world = change or PLACE_LAME, f = PINCE.f, p = PINCE.p }
end

-- Appuis : un pied devant l'autre, le poids sur la jambe arrière.
local APPUIS = { R = { 0.62, 0.42, -16, 0, 0 }, L = { -0.55, -0.42, 6, 0, 0 } }

ForgeAnimData.gestes = {
	-- Peser une matière dans chaque main, regarder l'une, puis l'autre.
	choisir = {
		id = "choisir",
		duree = 2.9,
		boucle = 0.5,
		objets = { "lingot" },
		keys = {
			{ t = 0 },
			{
				t = 0.5,
				ease = { "Quad", "Out" },
				hips = { y = -0.08 },
				chest = { lean = 7, yaw = 0 },
				head = { lean = 12, yaw = -14 },
				R = { 0.72, -0.82, -1.08, f = { -0.15, 0.1, -1 }, p = { -0.1, 1, 0 } },
				L = { -0.72, -0.98, -1.02, f = { 0.15, 0.1, -1 }, p = { 0.1, 1, 0 } },
			},
			{
				t = 1.25,
				chest = { yaw = -6, tilt = 2 },
				head = { yaw = -16, lean = 14 },
				R = { 0.72, -0.62, -1.12 },
				L = { -0.72, -1.08, -1 },
			},
			{
				t = 2.1,
				chest = { yaw = 6, tilt = -2 },
				head = { yaw = 16, lean = 14 },
				R = { 0.72, -1, -1.02 },
				L = { -0.72, -0.78, -1.1 },
			},
			{ t = 2.9, chest = { yaw = 0, tilt = 0 }, head = { yaw = -14 } },
		},
	},

	-- La lame au feu, la main droite tire la chaîne du soufflet : descente franche, remontée lente.
	chauffer = {
		id = "chauffer",
		duree = 2.1,
		boucle = 0.5,
		impact = 0.5,
		objets = { "pince" },
		keys = {
			{ t = 0 },
			{
				t = 0.5,
				ease = { "Quad", "Out" },
				hips = { y = -0.16, yaw = 0 },
				chest = { lean = 10, yaw = -6, tilt = -3 },
				head = { lean = 6, yaw = 10 },
				R = { world = { 1.05, 5.05, -0.95 }, f = { 0, 0.6, -0.8 }, p = { -1, 0, 0 } },
				L = pince(),
				feet = APPUIS,
			},
			{
				t = 1.0,
				ease = { "Quad", "In" },
				hips = { y = -0.3 },
				chest = { lean = 17, yaw = -2, tilt = 2 },
				head = { lean = 10, yaw = 6 },
				R = { world = { 1, 3.55, -0.98 }, f = { 0, 0.1, -1 } },
			},
			{ t = 1.18, ease = { "Quad", "Out" }, R = { world = { 1, 3.62, -0.98 } } },
			{
				t = 2.1,
				ease = { "Sine", "InOut" },
				hips = { y = -0.16 },
				chest = { lean = 10, yaw = -6, tilt = -3 },
				head = { lean = 6, yaw = 10 },
				R = { world = { 1.05, 5.05, -0.95 }, f = { 0, 0.6, -0.8 } },
			},
		},
	},

	-- Le marteau : montée ample, une retenue, la chute rapide, le rebond. Tout le corps descend avec lui.
	frapper = {
		id = "frapper",
		duree = 1.45,
		boucle = 0.45,
		impact = 0.52,
		objets = { "pince", "marteau" },
		keys = {
			{ t = 0 },
			{
				t = 0.45,
				ease = { "Quad", "Out" },
				hips = { y = -0.2 },
				chest = { lean = 15, yaw = 0 },
				head = { lean = 14, yaw = 0 },
				R = { world = { 0.62, 3.6, -1.1 }, f = { 0, -0.5, -0.85 }, p = { -1, 0, 0 } },
				L = pince(),
				feet = APPUIS,
			},
			{
				t = 0.78,
				ease = { "Sine", "Out" },
				hips = { y = -0.08, yaw = -5 },
				chest = { lean = 3, yaw = -18, tilt = -4 },
				head = { lean = 16, yaw = 12 },
				R = { 0.8, 0.62, -0.42, f = { 0, 1, -0.25 }, p = { -1, 0, 0 } },
			},
			{ t = 0.86, ease = { "Sine", "InOut" }, R = { 0.82, 0.68, -0.36 } },
			{
				t = 0.97,
				ease = { "Quad", "In" },
				hips = { y = -0.32, yaw = 2 },
				chest = { lean = 24, yaw = 9, tilt = 3 },
				head = { lean = 10, yaw = -6 },
				R = { world = { 0.05, 3.2, -0.95 }, f = { 0, -1, 0.02 }, p = { -1, 0, 0 } },
			},
			{
				t = 1.12,
				ease = { "Quad", "Out" },
				hips = { y = -0.26 },
				chest = { lean = 19, yaw = 5 },
				R = { world = { 0.45, 3.42, -1.1 }, f = { 0, -0.75, -0.65 } },
			},
			{
				t = 1.45,
				ease = { "Sine", "InOut" },
				hips = { y = -0.2, yaw = 0 },
				chest = { lean = 15, yaw = 0, tilt = 0 },
				head = { lean = 14, yaw = 0 },
				R = { world = { 0.62, 3.6, -1.1 }, f = { 0, -0.5, -0.85 } },
			},
		},
	},

	-- La trempe : la lame monte, une seconde suspendue, puis elle plonge ; le corps recule devant la vapeur.
	tremper = {
		id = "tremper",
		duree = 3.4,
		impact = 1.05,
		objets = { "seau", "lame_plongee" },
		keys = {
			{ t = 0 },
			{
				t = 0.55,
				ease = { "Quad", "Out" },
				hips = { y = -0.02 },
				chest = { lean = -3, yaw = 6 },
				head = { lean = 4, yaw = 4 },
				L = { -0.42, 0.35, -1.2, f = { 0.1, 0.15, -1 }, p = { 1, 0, 0.1 } },
				R = { 0.8, -1.1, -0.7, f = { 0, -0.4, -0.9 }, p = { -1, -0.2, 0 } },
				feet = APPUIS,
			},
			{ t = 0.82, L = { -0.42, 0.42, -1.18 } },
			{
				t = 1.05,
				ease = { "Quad", "In" },
				hips = { y = -0.3 },
				chest = { lean = 20, yaw = 4 },
				head = { lean = 12 },
				L = { world = { -0.34, 3.28, -1.36 }, f = { 0.1, -0.1, -1 }, p = { 1, 0, 0.1 } },
			},
			{
				t = 1.35,
				ease = { "Quad", "Out" },
				hips = { y = -0.24 },
				chest = { lean = 12, yaw = 10 },
				head = { lean = 2, yaw = 12, tilt = -4 },
				R = { 0.62, 0.1, -0.86, f = { -0.3, 0.9, -0.4 }, p = { -0.2, -0.1, -1 } },
			},
			{
				t = 2.4,
				head = { lean = 6, yaw = 4, tilt = 0 },
				L = { world = { -0.34, 3.22, -1.36 } },
			},
			{
				t = 3.4,
				ease = { "Quad", "InOut" },
				hips = { y = -0.1 },
				chest = { lean = 4, yaw = 4 },
				head = { lean = 16, yaw = -4 },
				L = { world = { -0.36, 4.3, -1.2 } },
				R = { 0.8, -1.1, -0.7, f = { 0, -0.4, -0.9 }, p = { -1, -0.2, 0 } },
			},
		},
	},

	-- La pierre va et vient sur le fil ; l'épaule pousse, la tête suit.
	finir = {
		id = "finir",
		duree = 1.6,
		boucle = 0.5,
		impact = 0.42,
		objets = { "pince", "pierre" },
		keys = {
			{ t = 0 },
			{
				t = 0.5,
				ease = { "Quad", "Out" },
				hips = { y = -0.2 },
				chest = { lean = 17, yaw = -5 },
				head = { lean = 20, yaw = 4 },
				R = {
					world = { 0.02, 3.02, -1.12 },
					f = { -0.5, -0.25, -0.85 },
					p = { 0, -1, 0.2 },
				},
				L = pince(),
				feet = APPUIS,
			},
			{
				t = 0.92,
				ease = { "Quad", "InOut" },
				chest = { lean = 23, yaw = 6 },
				head = { lean = 18, yaw = -2 },
				R = { world = { 0.3, 3, -1.72 } },
			},
			{
				t = 1.6,
				ease = { "Sine", "InOut" },
				chest = { lean = 17, yaw = -5 },
				head = { lean = 20, yaw = 4 },
				R = { world = { 0.02, 3.02, -1.12 } },
			},
		},
	},

	-- La lame finie, levée devant soi : on la regarde, elle est à nous.
	montrer = {
		id = "montrer",
		duree = 1.5,
		objets = { "arme" },
		keys = {
			{ t = 0 },
			{
				t = 0.3,
				ease = { "Quad", "Out" },
				hips = { y = -0.12 },
				chest = { lean = 9, yaw = -8 },
				head = { lean = 16, yaw = 0 },
				R = { 0.5, -1.15, -0.95, f = { 0, -0.15, -1 }, p = { -1, 0, 0 } },
				L = { -0.4, -1.15, -0.95, f = { 0.3, -0.1, -1 }, p = { 0.6, 0.8, 0 } },
			},
			{
				t = 0.95,
				ease = { "Back", "Out" },
				hips = { y = 0 },
				chest = { lean = -5, yaw = -4 },
				head = { lean = -8, yaw = -6 },
				R = { 0.34, 0.12, -1.24, f = { 0, 0.12, -1 }, p = { -1, 0, 0 } },
				L = { -0.7, -1.2, -0.72, f = { 0.2, -0.4, -0.9 }, p = { 0.8, 0.5, 0 } },
			},
			{
				t = 1.5,
				ease = { "Sine", "InOut" },
				chest = { lean = -1 },
				R = { 0.34, 0.02, -1.24 },
			},
		},
	},
} :: { [string]: Geste }

-- Outils. `metal` : pièce dont la couleur suit la chaleur du métal (ForgeGestesData.couleurs).
-- `chaud` : chaleur de départ de cette pièce quand rien ne l'indique.
ForgeAnimData.objets = {
	lingot = {
		modele = "lingot",
		appear = 0.1,
		open = { 9, 9.1 },
		stations = { { t = 0, on = "R", at = { -0.24, -0.25, 0 } } },
		parts = {
			{ size = { 0.22, 0.3, 0.72 }, color = "iron", metal = true },
			{ size = { 0.16, 0.22, 0.78 }, color = "iron", metal = true },
		},
	},
	pince = {
		modele = "pince",
		appear = 0.08,
		open = { 9, 9.1 },
		light = 9,
		stations = { { t = 0, on = "L", at = { 0, -0.12, 0 } } },
		parts = {
			{
				size = { 0.07, 0.08, 1.05 },
				color = "iron",
				pivot = { 0.07, 0, 0.02 },
				rot = { 0, 4, 0 },
			} :: any,
			{
				size = { 0.07, 0.08, 1.05 },
				color = "iron",
				pivot = { -0.07, 0, 0.02 },
				rot = { 0, -4, 0 },
			},
			{ size = { 0.2, 0.12, 0.12 }, color = "iron", pivot = { 0, 0, -0.42 } },
			-- La lame : une ébauche épaisse, une pointe, un dos ; elle rougit.
			{
				size = { 0.3, 0.1, 1.25 },
				color = "iron",
				pivot = { 0, 0, -1.12 },
				metal = true,
				glow = true,
			},
			{
				size = { 0.2, 0.08, 0.36 },
				color = "iron",
				pivot = { 0, 0, -1.86 },
				metal = true,
				glow = true,
			},
			{
				size = { 0.1, 0.13, 1.1 },
				color = "iron",
				pivot = { 0, 0, -1.06 },
				metal = true,
				glow = true,
			},
		},
	},
	marteau = {
		modele = "marteau_forge",
		appear = 0.08,
		open = { 9, 9.1 },
		stations = { { t = 0, on = "R", at = { 0, -0.12, 0 } } },
		parts = {
			{ size = { 0.13, 0.13, 1.35 }, color = "wood", pivot = { 0, 0, -0.32 } },
			{ size = { 0.17, 0.17, 0.4 }, color = "leatherDark", pivot = { 0, 0, 0.12 } },
			{ size = { 0.34, 0.72, 0.34 }, color = "iron", pivot = { 0, 0, -0.98 } },
			{ size = { 0.4, 0.12, 0.4 }, color = "iron", pivot = { 0, -0.36, -0.98 } },
			{ size = { 0.36, 0.08, 0.36 }, color = "brass", pivot = { 0, 0.1, -0.98 } },
		},
	},
	-- Pierre à polir, sous la paume.
	pierre = {
		modele = "pierre_a_polir",
		appear = 0.08,
		open = { 9, 9.1 },
		stations = { { t = 0, on = "R", at = { -0.2, -0.22, 0 } } },
		parts = {
			{ size = { 0.14, 0.62, 0.3 }, color = "parchmentEdge" },
			{ size = { 0.1, 0.66, 0.24 }, color = "rope" },
		},
	},
	-- Seau cerclé posé devant soi : l'eau s'ouvre quand la lame entre.
	seau = {
		modele = "seau",
		appear = 0.05,
		open = { 1.02, 1.2 },
		stations = { { t = 0, on = "body", at = { -0.3, 0, -1.62 } } },
		parts = {
			{
				size = { 1.5, 1.25, 1.25 },
				shape = "cylinder",
				rot = { 0, 0, 90 },
				color = "wood",
				pivot = { 0, 0.8, 0 },
			},
			{
				size = { 0.16, 1.34, 1.34 },
				shape = "cylinder",
				rot = { 0, 0, 90 },
				color = "iron",
				pivot = { 0, 0.4, 0 },
			},
			{
				size = { 0.16, 1.34, 1.34 },
				shape = "cylinder",
				rot = { 0, 0, 90 },
				color = "iron",
				pivot = { 0, 1.25, 0 },
			},
			{
				size = { 0.05, 1.08, 1.08 },
				shape = "cylinder",
				rot = { 0, 0, 90 },
				color = "leatherBlue",
				pivot = { 0, 1.55, 0 },
			},
		},
	},
	-- La même pince, retournée dans le poing : la lame pend et plonge.
	lame_plongee = {
		modele = "pince",
		appear = 0.08,
		open = { 9, 9.1 },
		light = 9,
		stations = { { t = 0, on = "L", at = { 0, -0.12, 0 }, rot = { 0, 180, 0 } } },
		parts = {
			{
				size = { 0.07, 0.08, 1.05 },
				color = "iron",
				pivot = { 0.07, 0, 0.02 },
				rot = { 0, 4, 0 },
			} :: any,
			{
				size = { 0.07, 0.08, 1.05 },
				color = "iron",
				pivot = { -0.07, 0, 0.02 },
				rot = { 0, -4, 0 },
			},
			{ size = { 0.2, 0.12, 0.12 }, color = "iron", pivot = { 0, 0, -0.42 } },
			{
				size = { 0.28, 0.09, 1.45 },
				color = "iron",
				pivot = { 0, 0, -1.22 },
				metal = true,
				glow = true,
			},
			{
				size = { 0.18, 0.07, 0.3 },
				color = "iron",
				pivot = { 0, 0, -2.05 },
				metal = true,
				glow = true,
			},
		},
	},
	-- Arme finie, tenue droite : manche gainé, garde, lame froide.
	arme = {
		modele = "epee_neuve",
		appear = 0.12,
		open = { 9, 9.1 },
		light = 6,
		stations = { { t = 0, on = "R", at = { 0, -0.12, 0 } } },
		parts = {
			{ size = { 0.15, 0.15, 0.72 }, color = "leatherDark" },
			{ size = { 0.22, 0.22, 0.16 }, color = "brass", pivot = { 0, 0, 0.44 } },
			{ size = { 0.18, 0.86, 0.13 }, color = "iron", pivot = { 0, 0, -0.42 } },
			{
				size = { 0.09, 0.32, 2.2 },
				color = "iron",
				pivot = { 0, 0, -1.58 },
				metal = true,
				glow = true,
			},
			{
				size = { 0.07, 0.2, 0.3 },
				color = "iron",
				pivot = { 0, 0, -2.8 },
				metal = true,
				glow = true,
			},
		},
	},
} :: { [string]: any }

return ForgeAnimData
