--!strict
-- Pays à planter, un par région : limites, lieux à laisser libres, perspectives à garder, foyers de bois.
-- Lu par PlanVegetation (hors ligne : tools/carte/plan_arbres.py ; Studio : tools/studio/planter_zone.luau).
-- x croît vers l'est, z vers le sud. Aucune logique ici.

local PlanVegetation = (require :: any)(
	if game ~= nil
		then (script :: any).Parent.Parent.logic.PlanVegetation
		else "../logic/PlanVegetation"
)
export type Zone = PlanVegetation.Zone

local PlantationData = {}

PlantationData.val_d_aube = {
	x0 = -3600,
	x1 = 1600,
	z0 = 4600,
	z1 = 9112,
	graine = 4107,
	partBoisee = 0.098,
	village = { x = -225, z = 7050, r = 380 },
	place = { { -262, 7150 }, { -166, 7104 }, { -226, 7082 } },
	-- Maisons posées (Studio, 27 décembre) : centre et rayon de l'emprise.
	maisons = {
		{ x = -192, z = 7112, r = 18 },
		{ x = -311, z = 7132, r = 34 },
		{ x = -122, z = 7022, r = 32 },
		{ x = -30, z = 7010, r = 28 },
		{ x = -180, z = 7175, r = 21 },
		{ x = -138, z = 7173, r = 23 },
		{ x = -55, z = 7083, r = 22 },
		{ x = -49, z = 7141, r = 31 },
		{ x = -3, z = 7078, r = 25 },
		{ x = -110, z = 7101, r = 24 },
		{ x = -295, z = 7048, r = 22 },
		{ x = -321, z = 7000, r = 24 },
		{ x = -265, z = 6973, r = 25 },
		{ x = -356, z = 7056, r = 23 },
		{ x = -378, z = 7115, r = 24 },
		{ x = -135, z = 6948, r = 25 },
		{ x = -55, z = 6928, r = 22 },
		{ x = -417, z = 7055, r = 24 },
		{ x = 5, z = 6942, r = 29 },
		{ x = 63, z = 7025, r = 23 },
		{ x = -367, z = 6856, r = 22 },
		{ x = -224, z = 7019, r = 22 },
		{ x = -290, z = 6927, r = 22 },
		{ x = 54, z = 7082, r = 23 },
		{ x = -471, z = 7047, r = 24 },
		{ x = -418, z = 6892, r = 24 },
		{ x = -543, z = 7115, r = 38 },
		{ x = -545, z = 7045, r = 30 }, -- écurie du passeur, à venir
		{ x = -500, z = 6775, r = 26 }, -- poste de garde, à venir
	},
	vergers = {
		{ x = -470, z = 7135, r = 58 }, -- Chemin des Vergers
		{ x = -620, z = 7060, r = 70 },
		{ x = 118, z = 6995, r = 46 },
	},
	-- Axes des chemins de la zone (Routes.lua, simplifiés à 4 studs) et rues du village ; `demi` : demi-largeur du sol usé.
	-- Dans Studio, la terre d'un chemin et celle d'un pré usé sont la même matière : seul le tracé les distingue.
	-- stylua: ignore
	routes = {
		{ demi = 12, axe = { -2940, 5060, -2950, 4991, -2934, 4923, -2934, 4839, -2891, 4736, -2791, 4619, -2722, 4572, -2666, 4508 } },
		{ demi = 8, axe = { -228, 7124, -318, 6934, -401, 6861, -469, 6754, -510, 6666, -576, 6615, -711, 6576, -822, 6559, -930, 6584, -1112, 6568, -1196, 6571, -1279, 6562, -1362, 6565, -1388, 6554, -1516, 6467, -1609, 6440, -1682, 6397, -1871, 6347, -2016, 6296, -2035, 6276, -2078, 6203, -2177, 6003, -2193, 5980, -2267, 5916, -2310, 5844, -2344, 5767, -2404, 5691, -2430, 5625, -2472, 5553, -2534, 5397, -2549, 5373, -2624, 5311, -2708, 5182, -2728, 5162, -2752, 5148, -2896, 5095, -2940, 5060 } },
		{ demi = 8, axe = { -2938, 5060, -2977, 5100, -3091, 5182, -3142, 5230, -3204, 5261, -3226, 5279, -3248, 5314, -3275, 5379, -3298, 5517, -3294, 5615, -3306, 5698, -3287, 5879, -3304, 5975, -3300, 6059, -3308, 6198, -3332, 6279, -3355, 6330, -3394, 6493, -3422, 6572, -3506, 6733, -3580, 6835, -3653, 6921 } },
		{ demi = 8, axe = { -230, 7130, -177, 7147, -121, 7149, -68, 7168, -18, 7193, 83, 7268, 102, 7288, 138, 7348, 192, 7412, 264, 7579, 347, 7653, 377, 7701, 504, 7850, 531, 7914, 652, 8008, 709, 8068, 702, 8138, 706, 8193, 698, 8248, 720, 8300, 775, 8341, 796, 8377, 814, 8459, 823, 8543, 804, 8594, 802, 8622, 827, 8672, 831, 8699, 829, 8727, 800, 8806, 804, 8875, 784, 8928, 771, 9010, 749, 9091, 705, 9179 } },
		{ demi = 6, axe = { -150, 7084, -90, 7062, -20, 7050, 60, 7058, 140, 7046, 215, 7058 } },
		{ demi = 5, axe = { -206, 7050, -196, 7000, -168, 6950, -150, 6905 } },
		{ demi = 5, axe = { -262, 7092, -330, 7078, -410, 7088, -500, 7070, -580, 7084 } },
		{ demi = 5, axe = { 40, 7056, 32, 7010, 4, 6970, -70, 6950 } },
	},
	foyers = {
		{ x = -1250, z = 5450, r = 520, poids = 0.42 }, -- forêt de feuillus du nord-ouest (plan des biomes)
		{ x = 480, z = 8450, r = 560, poids = 0.24 }, -- et du sud-est
		{ x = -1550, z = 8150, r = 700, poids = 0.06 }, -- le sud-ouest n'est plus nu
		{ x = 1050, z = 5900, r = 420, poids = -0.10 }, -- le nord-est garde de grands prés
		{ x = -1120, z = 6340, r = 250, poids = 0.44 }, -- bois au-dessus de la route du Festival
		{ x = -2040, z = 5760, r = 280, poids = 0.40 },
		{ x = 420, z = 7420, r = 230, poids = 0.24 }, -- bosquets de la route des Roseaux
		{ x = -3560, z = 6100, r = 300, poids = -0.40 }, -- au-delà du fleuve, personne ne passe
		{ x = -640, z = 7480, r = 220, poids = 0.20 }, -- derrière les vergers
	},
	reserves = {
		{ x = -100, z = 7440, r = 215 }, -- Colosse
		{ x = -1580, z = 5450, r = 160 }, -- Champ des Lueurs
		{ x = -2870, z = 8940, r = 130 }, -- ferme brûlée
		{ x = -2950, z = 5050, r = 640 }, -- Brèchemoulin et ses abords
	},
	vues = {
		{ x1 = -470, z1 = 6735, x2 = -192, z2 = 7112, l = 34 }, -- arrivée par le pont : le clocher
		{ x1 = -470, z1 = 6735, x2 = -100, z2 = 7440, l = 46 }, -- et le Colosse derrière lui
		{ x1 = -215, z1 = 7110, x2 = -100, z2 = 7440, l = 60 }, -- la place vers le Colosse
		{ x1 = -215, z1 = 7100, x2 = -390, z2 = 6500, l = 40 }, -- la place vers la Tour de la Guilde
	},
} :: Zone

return PlantationData
